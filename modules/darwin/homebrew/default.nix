{inputs, ...}: {
  imports = [
    inputs.nix-homebrew.darwinModules.nix-homebrew
  ];

  nix-homebrew = {
    enable = true;
    user = "rivaldo";
    enableRosetta = true;
    autoMigrate = false;

    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
    mutableTaps = false;
  };

  homebrew = {
    enable = true;

    onActivation = {
      autoUpdate = false;
      cleanup = "uninstall";
      upgrade = true;
    };

    brews = [
      "mole"
      "tailscale"
      "uv"
    ];

    casks = [
      "chatgpt"
      "claude"
      "grok-bot"
      "ghostty"
      "google-chrome"
      "herdr-app"
      "iterm2"
      "keepassxc"
      "obs"
      "pritunl"
      "raycast"
      "rex-app"
      "telegram"
      "vlc"
      "grok-build-app"
    ];

    taps = [
      "homebrew/core"
      "homebrew/cask"
    ];
  };
}
