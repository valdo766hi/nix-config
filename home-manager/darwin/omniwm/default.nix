{
  lib,
  pkgs,
  ...
}: let
  files = {
    "settings.luau" = ./settings.luau;
    "shell/shell.luau" = ./shell/shell.luau;
  };
in {
  home.activation.omniwmSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settings_dir="$HOME/.config/omniwm"
    run ${pkgs.coreutils}/bin/mkdir -p "$settings_dir/shell"
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: src: ''
        settings_file="$settings_dir/${name}"
        settings_tmp="$settings_file.nix-tmp"
        run ${pkgs.coreutils}/bin/install -m 600 ${src} "$settings_tmp"
        run ${pkgs.coreutils}/bin/mv -f "$settings_tmp" "$settings_file"
      '')
      files)}

    run /usr/bin/defaults write -g NSConvolutionOverride1 -float 8.0
    run /usr/bin/defaults write -g NSConvolutionOverride2 -float 8.0
  '';
}
