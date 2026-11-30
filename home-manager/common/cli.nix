{
  lib,
  pkgs,
  ...
}: {
  programs.atuin = {
    enable = true;
    # Fish integration emits `bind -k up`; shell.nix applies a sed workaround.
    enableFishIntegration = false;
  };

  programs.bat = {
    enable = true;
    themes."Catppuccin Mocha".src = ./Catppuccin-mocha.tmTheme;
    config = {
      theme = "Catppuccin Mocha";
      style = "plain";
      pager = "never";
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.eza = {
    enable = true;
    enableFishIntegration = true;
    icons = "auto";
    git = true;
  };

  xdg.configFile."hunk/config.toml".text = ''
    theme = "catppuccin-mocha"
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = ["/run/secrets/rendered/ssh-config"];
  };

  programs.tmux = {
    enable = true;
    shell = lib.getExe pkgs.fish;
    mouse = true;
    extraConfig = ''
      set -g extended-keys always
    '';
  };

  programs.zoxide.enable = true;
}
