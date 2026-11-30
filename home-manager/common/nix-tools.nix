{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [inputs.nix-index-database.homeModules.default];

  # `nh os switch` / `nh darwin switch`: build progress, a closure diff, then activation.
  programs.nh = {
    enable = true;
    flake = config.dotfiles.path;
  };

  # Prebuilt index: unknown commands name their package, and `, <cmd>` runs one uninstalled.
  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;

  # Summarize what each switch added, removed or upgraded.
  home.activation.changesReport = lib.hm.dag.entryAnywhere ''
    if [[ -v oldGenPath && "$oldGenPath" != "$newGenPath" ]]; then
      ${lib.getExe pkgs.dix} diff "$oldGenPath" "$newGenPath" || true
    fi
  '';
}
