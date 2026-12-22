{
  inputs,
  forAllSystems,
  pkgsFor,
  homes,
}: let
  inherit (inputs) self;
  linuxPkgs = pkgsFor.x86_64-linux;
  linuxHome = homes.x86_64-linux;
  linuxFiles = linuxHome.config.home.file;

  nushellTests = testPkgs:
    testPkgs.lib.mapAttrsToList (name: profile:
      testPkgs.writeText "nushell-${name}.nu" ''
        use std/assert
        source ${testPkgs.writeText "nushell-env-${name}.nu" profile.config.programs.nushell.envFile.text}

        let npmBin = ($env.HOME | path join ".npm-global" "bin")
        $env.PATH = ["/usr/bin"]
        _path_prepend $npmBin
        _path_prepend $npmBin
        assert equal $env.PATH [$npmBin "/usr/bin"]

        $env.PATH = "/usr/bin"
        _path_prepend $npmBin
        assert equal $env.PATH [$npmBin "/usr/bin"]

        $env.PATH = ""
        _path_prepend $npmBin
        _path_prepend ($env.HOME | path join "missing")
        assert equal $env.PATH [$npmBin]

        assert (nu-check --debug ${testPkgs.writeText "nushell-config-${name}.nu"
          profile.config.home.file."${profile.config.programs.nushell.configDir}/config.nu".text})
      '')
    self.homeConfigurations;

  mkNushellCheck = testPkgs: profile: let
    cfg = profile.config;
    configFiles = cfg.home.file;
    startupTest = testPkgs.writeText "nushell-startup.nu" ''
      use std/assert
      # Exercise cleanup even when integrations don't start background jobs.
      job spawn { sleep 1min } | ignore
      job list | each {|job| try { job kill $job.id }} | ignore
      assert equal $env.STARSHIP_SHELL "nu" "Starship was not initialized"
      assert equal ($env.PROMPT_COMMAND | describe) "closure" "Missing Starship prompt"
      assert equal $env.NPM_CONFIG_PREFIX "${cfg.home.homeDirectory}/.npm-global" "env.nu was not loaded"
      assert (not ($env.ATUIN_SESSION? | is-empty)) "Atuin was not initialized"
      assert equal (which cd | get 0.type) "alias" "Zoxide was not initialized"
      assert ((do $env.PROMPT_COMMAND | ansi strip | str trim) != "")
      assert equal $env.TEST_DOUBLE "abc'def'" "envsource corrupted double-quoted value"
      assert equal $env.TEST_SINGLE '"xyz"' "envsource corrupted single-quoted value"
      assert equal $env.TEST_NESTED "'inner'" "envsource stripped nested quotes"
      envsource --quiet ($env.HOME | path join "structured.toml")
      assert equal $env.TEST_RAW "from-toml-ext" "envsource did not read file as raw text"
      print "nushell startup test passed"
    '';
  in
    testPkgs.runCommand "check-nushell-config" {
      nativeBuildInputs = [testPkgs.nushell cfg.programs.atuin.package cfg.programs.zoxide.package];
    } ''
      export HOME="$TMPDIR/home"
      export XDG_CONFIG_HOME="$HOME/.config"
      export XDG_DATA_HOME="$HOME/.local/share"
      export STARSHIP_CONFIG="$HOME/starship.toml"
      export TERM=xterm-256color
      autoload="$XDG_DATA_HOME/nushell/vendor/autoload"
      mkdir -p "$HOME/.npm-global/bin" "$XDG_CONFIG_HOME/nushell" "$autoload"
      printf 'format = "$character"\n' > "$STARSHIP_CONFIG"
      cat > "$HOME/.test-shell-secrets" <<'EOF'
      export TEST_DOUBLE="abc'def'"
      export TEST_SINGLE='"xyz"'
      export TEST_NESTED="'inner'"
      EOF
      printf 'export TEST_RAW="from-toml-ext"\n' > "$HOME/structured.toml"
      cp ${configFiles."${cfg.programs.nushell.configDir}/config.nu".source} "$XDG_CONFIG_HOME/nushell/config.nu"
      cp ${configFiles."${cfg.programs.nushell.configDir}/env.nu".source} "$XDG_CONFIG_HOME/nushell/env.nu"
      ${testPkgs.lib.concatMapStringsSep "\n" (name: ''
        ln -s ${cfg.xdg.dataFile."nushell/vendor/autoload/${name}.nu".source} "$autoload/${name}.nu"
      '') ["starship" "atuin" "zoxide"]}

      # Test startup against a fixture secrets file instead of the host's sops-managed secrets.
      substituteInPlace "$XDG_CONFIG_HOME/nushell/config.nu" \
        --replace-fail '"/run/secrets/rendered/shell-secrets"' "\"$HOME/.test-shell-secrets\""

      ${testPkgs.lib.optionalString testPkgs.stdenv.hostPlatform.isDarwin ''
        fallback="$HOME/Library/Application Support/nushell"
        mkdir -p "$fallback/vendor"
        cp ${configFiles."Library/Application Support/nushell/config.nu".source} "$fallback/config.nu"
        cp ${configFiles."Library/Application Support/nushell/env.nu".source} "$fallback/env.nu"
        substituteInPlace "$fallback/config.nu" \
          --replace-fail '"/run/secrets/rendered/shell-secrets"' "\"$HOME/.test-shell-secrets\""
        test "$(readlink ${configFiles."Library/Application Support/nushell/vendor/autoload".source})" = "${cfg.xdg.dataHome}/nushell/vendor/autoload"
        ln -s "$XDG_DATA_HOME/nushell/vendor/autoload" "$fallback/vendor/autoload"
      ''}

      for script in ${testPkgs.lib.escapeShellArgs (nushellTests testPkgs)}; do
        nu --no-config-file "$script"
      done
      startup_out=$(nu --no-history --execute 'try { source ${startupTest}; exit 0 } catch {|err| print --stderr $err.msg; exit 1 }')
      test "$startup_out" = "nushell startup test passed"
      startup_out=$(env -u XDG_CONFIG_HOME -u XDG_DATA_HOME nu --no-history --execute 'try { source ${startupTest}; exit 0 } catch {|err| print --stderr $err.msg; exit 1 }')
      test "$startup_out" = "nushell startup test passed"
      touch $out
    '';

  mkClaudeCheck = testPkgs: profile: let
    fixtureScript =
      testPkgs.writeText "claude-settings-fixture.sh"
      profile.config.home.activation.claudeCodeSettings.data;
  in
    testPkgs.runCommand "check-claude-settings" {
      nativeBuildInputs = [testPkgs.bash testPkgs.jq testPkgs.python3];
    } ''
      cp ${../home-manager/common/claude-code/merge-settings.test.sh} merge-settings.test.sh
      cp ${../home-manager/common/claude-code/merge-settings.jq} merge-settings.jq
      cp ${../home-manager/common/claude-code/statusline.test.sh} statusline.test.sh
      cp ${../home-manager/common/claude-code/statusline.jq} statusline.jq
      bash merge-settings.test.sh ${fixtureScript}
      bash statusline.test.sh
      touch $out
    '';

  mkCodexCheck = testPkgs: profile: let
    fixtureScript =
      testPkgs.writeText "codex-config-fixture.sh"
      profile.config.home.activation.codexConfig.data;
  in
    testPkgs.runCommand "check-codex-config" {
      nativeBuildInputs = [testPkgs.bash testPkgs.python3];
    } ''
      python3 - ${fixtureScript} <<'PY'
      import os
      import stat
      import subprocess
      import sys
      import tempfile
      import tomllib
      from pathlib import Path

      script = sys.argv[1]

      def run_script(home, dry_run=False):
          env = {"HOME": str(home), "PATH": os.environ["PATH"]}
          if dry_run:
              env["DRY_RUN"] = ""
          return subprocess.run(["bash", script], env=env, capture_output=True, text=True, check=True)

      with tempfile.TemporaryDirectory() as tmp:
          root = Path(tmp)

          # Missing ~/.codex directory and DRY_RUN
          fresh = root / "fresh"
          fresh.mkdir()
          run_script(fresh, dry_run=True)
          assert not (fresh / ".codex").exists()
          run_script(fresh)
          cfg = fresh / ".codex/config.toml"
          assert stat.S_IMODE(cfg.stat().st_mode) == 0o600
          data = tomllib.loads(cfg.read_text())
          assert data["mcp_servers"]["context7"]["bearer_token_env_var"] == "CONTEXT7_API_KEY"
          assert data["mcp_servers"]["exa"]["url"] == "https://mcp.exa.ai/mcp"

          # Preserve user keys, comments, and custom servers; idempotent on re-run
          existing = root / "existing"
          (existing / ".codex").mkdir(parents=True)
          ecfg = existing / ".codex/config.toml"
          ecfg.write_text('# user comment\nmodel = "o3"\n\n[mcp_servers.custom]\nurl = "https://example.com"\n')
          run_script(existing)
          once = ecfg.read_text()
          assert "# user comment" in once
          edata = tomllib.loads(once)
          assert edata["model"] == "o3"
          assert edata["mcp_servers"]["custom"]["url"] == "https://example.com"
          assert edata["mcp_servers"]["exa"]["url"] == "https://mcp.exa.ai/mcp"
          run_script(existing)
          assert ecfg.read_text() == once

          # Replace symlink with writable regular file
          linked = root / "linked"
          (linked / ".codex").mkdir(parents=True)
          target = root / "readonly.toml"
          target.write_text('model = "keep"\n')
          lcfg = linked / ".codex/config.toml"
          lcfg.symlink_to(target)
          run_script(linked)
          assert not lcfg.is_symlink()
          assert tomllib.loads(lcfg.read_text())["model"] == "keep"

          # Skip invalid TOML and non-table mcp_servers without failing activation
          for name, content in [("invalid", "[broken\n"), ("nontable", 'mcp_servers = "bad"\n')]:
              bad = root / name
              (bad / ".codex").mkdir(parents=True)
              bcfg = bad / ".codex/config.toml"
              bcfg.write_text(content)
              res = run_script(bad)
              assert "warning:" in res.stderr
              assert bcfg.read_text() == content
      PY
      touch $out
    '';

  mkFormattingCheck = testPkgs: let
    nixSources = testPkgs.lib.fileset.toSource {
      root = ../.;
      fileset = testPkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ../.;
    };
  in
    testPkgs.runCommand "check-formatting" {
      nativeBuildInputs = [testPkgs.alejandra];
    } ''
      alejandra --check ${nixSources}
      touch $out
    '';

  mkCacheSyncCheck = testPkgs: let
    flakeCaches = (import ../flake.nix).nixConfig;
    caches = import ../caches.nix;
  in
    assert flakeCaches."extra-substituters" == caches.substituters;
    assert flakeCaches."extra-trusted-public-keys" == caches.trustedPublicKeys;
      testPkgs.runCommand "check-cache-sync" {} "touch $out";

  commonChecks = forAllSystems (system: let
    testPkgs = pkgsFor.${system};
    profile = homes.${system};
  in {
    cache-sync = mkCacheSyncCheck testPkgs;
    claude-settings = mkClaudeCheck testPkgs profile;
    codex-config = mkCodexCheck testPkgs profile;
    formatting = mkFormattingCheck testPkgs;
    pi-tools = testPkgs.callPackage ../home-manager/common/pi/check.nix {
      packageSpecs = profile.config.programs.pi-coding-agent.settings.packages;
    };
    pi-config = testPkgs.runCommand "check-pi-config" {nativeBuildInputs = [testPkgs.python3];} ''
      python ${../pkgs/configured-apps/pi_smoke_test.py} ${self.packages.${system}.pi}/bin/pi
      touch $out
    '';
    neovim-config = testPkgs.runCommand "check-neovim-config" {} ''
      export HOME="$TMPDIR/home"
      export XDG_CONFIG_HOME="$HOME/.config"
      export XDG_DATA_HOME="$HOME/.local/share"
      export XDG_STATE_HOME="$HOME/.local/state"
      export XDG_CACHE_HOME="$HOME/.cache"
      mkdir -p "$HOME"
      cd "$HOME"
      ${self.packages.${system}.neovim}/bin/nvim --headless \
        -c "luafile ${../home-manager/common/nvf/smoke-test.lua}"
      touch $out
    '';
    nushell-config = mkNushellCheck testPkgs profile;
  });

  linuxChecks = {
    configurations =
      assert self.nixosConfigurations.thinker.config.system.build.toplevel.drvPath != "";
      assert self.darwinConfigurations."Rivaldos-MacBook-Pro".system.drvPath != "";
        linuxPkgs.runCommand "check-configurations" {} "touch $out";

    inherit (self.packages.x86_64-linux) rtk neovim yazi lazygit pi pig;

    pig-config = linuxPkgs.runCommand "check-pig-config" {nativeBuildInputs = [linuxPkgs.jq];} ''
      jq -e '.defaultTools == [] and .theme == "catppuccin-mocha" and .defaultProvider == "openai-codex"' ${linuxFiles.".pig/agent/settings.json".source} > /dev/null
      jq -e '.name == "catppuccin-mocha"' ${linuxFiles.".pig/agent/themes/catppuccin-mocha.json".source} > /dev/null
      test -s ${linuxFiles.".pig/agent/APPEND_SYSTEM.md".source}
      touch $out
    '';

    home-profile = linuxHome.activationPackage;
  };
in
  commonChecks
  // {
    x86_64-linux = commonChecks.x86_64-linux // linuxChecks;
  }
