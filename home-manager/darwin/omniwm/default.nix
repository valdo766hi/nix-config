{
  lib,
  pkgs,
  ...
}: {
  home.activation.omniwmSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settings_dir="$HOME/.config/omniwm"
    run ${pkgs.coreutils}/bin/mkdir -p "$settings_dir/shell"
    for name in settings.toml shell/shell.toml; do
      settings_file="$settings_dir/$name"
      settings_tmp="$settings_file.nix-tmp"
      run ${pkgs.coreutils}/bin/install -m 600 ${./.}/"$name" "$settings_tmp"
      run ${pkgs.coreutils}/bin/mv -f "$settings_tmp" "$settings_file"
    done

    run /usr/bin/defaults write -g NSConvolutionOverride1 -float 8.0
    run /usr/bin/defaults write -g NSConvolutionOverride2 -float 8.0
  '';
}
