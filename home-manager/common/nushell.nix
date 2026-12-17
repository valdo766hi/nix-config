{
  config,
  pkgs,
  lib,
  ...
}: let
  autoload = pkgs.runCommand "nushell-vendor-autoload" {} ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME" "$out"
    ${lib.getExe config.programs.starship.package} init nu > "$out/starship.nu"
    ${lib.getExe config.programs.atuin.package} init nu > "$out/atuin.nu"
    ${lib.getExe config.programs.zoxide.package} init nushell --cmd cd > "$out/zoxide.nu"
  '';
in {
  # Keep vendor autoload as the single integration owner.
  home.shell.enableNushellIntegration = false;
  programs.nushell.enable = true;
  programs.nushell.loadSessionVariables = true;

  # macOS uses these paths when the launching shell has no XDG variables.
  home.file = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    "Library/Application Support/nushell/config.nu".source =
      config.home.file."${config.programs.nushell.configDir}/config.nu".source;
    "Library/Application Support/nushell/env.nu".source =
      config.home.file."${config.programs.nushell.configDir}/env.nu".source;
    "Library/Application Support/nushell/history.txt".source =
      config.lib.file.mkOutOfStoreSymlink "${config.programs.nushell.configDir}/history.txt";
    "Library/Application Support/nushell/vendor/autoload".source =
      config.lib.file.mkOutOfStoreSymlink "${config.xdg.dataHome}/nushell/vendor/autoload";
  };

  xdg.dataFile = lib.genAttrs (map (name: "nushell/vendor/autoload/${name}.nu") ["starship" "atuin" "zoxide"]) (path: {
    source = "${autoload}/${baseNameOf path}";
  });

  programs.nushell.envFile.text = ''
    if ($env.TERM? | default "" | is-empty) {
      $env.TERM = "xterm-256color"
    }

    def --env _path_prepend [p: string] {
      if not ($p | path exists) {
        return
      }

      let current = ($env.PATH? | default [])
      let parts = if ($current | describe) == "string" {
        if $current == "" { [] } else { $current | split row (char esep) }
      } else {
        $current
      }
      $env.PATH = ($parts | prepend $p | uniq)
    }

    ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      _path_prepend "/opt/homebrew/sbin"
      _path_prepend "/opt/homebrew/bin"

      if ("/opt/homebrew" | path exists) {
        $env.HOMEBREW_PREFIX = "/opt/homebrew"
        $env.HOMEBREW_CELLAR = "/opt/homebrew/Cellar"
        $env.HOMEBREW_REPOSITORY = "/opt/homebrew"
      }
    ''}
  '';

  programs.nushell.configFile.text = ''
    const secrets = "/run/secrets/rendered/shell-secrets"

    def --env envsource [file: path, --quiet] {
      if not ($file | path exists) {
        error make { msg: $"envsource: file not found: ($file)" }
      }

      for l in (open --raw $file | lines) {
        let line = ($l | str trim)
        if ($line == "" or ($line | str starts-with "#")) {
          continue
        }

        let cleaned = (
          if ($line | str starts-with "export ") {
            $line | str replace -r '^export[ \t]+' ""
          } else {
            $line
          }
        )

        let m = ($cleaned | parse -r '^(?P<key>[A-Za-z_][A-Za-z0-9_]*)=(?P<value>.*)$')
        if ($m | is-empty) {
          continue
        }

        let key = ($m.0.key | str trim)
        let raw = ($m.0.value | str trim | str replace -r ';$' "")
        let val = if (($raw | str starts-with '"') and ($raw | str ends-with '"') and ($raw | str length) >= 2) {
          $raw | str replace -r '^"(.*)"$' '$1'
        } else if (($raw | str starts-with "'") and ($raw | str ends-with "'") and ($raw | str length) >= 2) {
          $raw | str replace -r "^'(.*)'$" '$1'
        } else {
          $raw
        }

        load-env { ($key): $val }
      }

      if not $quiet {
        print $"Sourced ($file)"
      }
    }

    if ($secrets | path exists) {
      envsource --quiet $secrets
    }
  '';
}
