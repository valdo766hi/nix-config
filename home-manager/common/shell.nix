{
  config,
  pkgs,
  lib,
  ...
}: let
  posixAliases.cd = "z";
  shellSecretsPath = "/run/secrets/rendered/shell-secrets";
  shellSecretsSource = ''
    if [ -r "${shellSecretsPath}" ]; then
      . "${shellSecretsPath}"
    fi
  '';
  atuinFishInit = pkgs.runCommand "atuin-init.fish" {} ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    ${lib.getExe config.programs.atuin.package} init fish | ${lib.getExe pkgs.gnused} 's/-k up/up/g' > "$out"
  '';
in {
  home.sessionVariables.NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
  home.sessionPath = ["${config.home.homeDirectory}/.npm-global/bin"];

  home.shellAliases =
    {
      g = "git";
      gs = "git status";
      ga = "git add";
      gc = "git commit";
      gp = "git push";
      gl = "git log --oneline --graph";
      ll = "ls -la";
      nv = "nvim";
      ff = "fastfetch";
      k = "kubectl";
      rebuild =
        if pkgs.stdenv.hostPlatform.isLinux
        then "nh os switch"
        else "nh darwin switch";
      update-flake = "nix flake update --flake ${config.dotfiles.path}";
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      bjg = ''echo "I use NixOS, BTW"'';
    };

  programs.bash = {
    enable = true;
    bashrcExtra = shellSecretsSource;
    profileExtra = shellSecretsSource;
    shellAliases = posixAliases;
  };

  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory;
    envExtra = shellSecretsSource;
    shellAliases = posixAliases;
  };

  programs.fish = {
    enable = true;
    shellAliases = posixAliases;

    interactiveShellInit = ''
      set -q TERM; or set -gx TERM "xterm-256color"
      set fish_greeting

      function envsource
        if test (count $argv) -eq 0; or test "$argv[1]" = "--help"
          echo "Usage: envsource <file>"
          return 0
        end

        set -l envfile $argv[1]
        if not test -f $envfile
          echo "Error: File '$envfile' not found"
          return 1
        end

        for line in (cat $envfile | string match -r -v '^[[:space:]]*(#|$)')
          set line (string trim -- $line)
          set line (string replace -r '^export[ \t]+' "" -- $line)
          set item (string split -m 1 '=' -- $line)
          if test (count $item) -ne 2
            echo "Skipping malformed line in '$envfile'" >&2
            continue
          end

          set -l key $item[1]
          if not string match -qr '^[A-Za-z_][A-Za-z0-9_]*$' -- $key
            echo "Skipping invalid variable name '$key' in '$envfile'" >&2
            continue
          end

          set -l value (string trim -- $item[2] | string replace -r ';$' "")
          if test (string length -- $value) -ge 2
            set -l first (string sub -s 1 -l 1 -- $value)
            set -l last (string sub -s -1 -l 1 -- $value)
            if test "$first" = '"' -a "$last" = '"'; or test "$first" = "'" -a "$last" = "'"
              set value (string sub -s 2 -e -1 -- $value)
            end
          end
          set -gx $key $value
        end
        echo "Sourced $envfile"
      end

      if test -f "${shellSecretsPath}"
        envsource "${shellSecretsPath}" >/dev/null
      end

      source ${atuinFishInit}

      ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
        if test -d /opt/homebrew
          set -gx HOMEBREW_PREFIX /opt/homebrew
          set -gx HOMEBREW_CELLAR /opt/homebrew/Cellar
          set -gx HOMEBREW_REPOSITORY /opt/homebrew
          fish_add_path --prepend /opt/homebrew/bin /opt/homebrew/sbin
        end
      ''}
    '';
  };
}
