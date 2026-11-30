{
  inputs,
  pkgs,
  home,
}: let
  inherit (pkgs) lib;
  inherit (pkgs.stdenv.hostPlatform) system;
  configuredApps = import ../pkgs/configured-apps {inherit lib pkgs;};
  inherit (pkgs.local) rtk;
in {
  inherit rtk;
  inherit (pkgs) herdr;
  home-manager = inputs.home-manager.packages.${system}.home-manager;
  default = rtk;
  neovim = configuredApps.mkNeovim {
    package = home.config.programs.nvf.finalPackage;
  };
  yazi = configuredApps.mkYazi {
    package = home.config.programs.yazi.package;
    yaziToml = home.config.xdg.configFile."yazi/yazi.toml".source;
    themeToml = home.config.xdg.configFile."yazi/theme.toml".source;
  };
  lazygit = configuredApps.mkLazygit {
    package = home.config.programs.lazygit.package;
    configFile = home.config.home.file."${home.config.xdg.configHome}/lazygit/config.yml".source;
  };
  pi = import ./pi {inherit configuredApps pkgs home;};
  pig = configuredApps.mkPiG {
    package = pkgs.local.pig;
  };
}
