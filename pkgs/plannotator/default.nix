{callPackage}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.29.15";
  url = asset: "https://github.com/backnotprop/plannotator/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "plannotator";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "plannotator-linux-x64";
        hash = "sha256-dlQN3KOFjtxn9ITNyYLXamQtWpwtzQMizExRjx99tZc=";
      };
      aarch64-darwin = {
        url = url "plannotator-darwin-arm64";
        hash = "sha256-oVpUWfZSiw++UV/FZ6De5UBDTc2grDlhTyMqULHA4+g=";
      };
    };
    meta = {
      description = "Interactive plan review tool for coding agents";
      homepage = "https://github.com/backnotprop/plannotator";
    };
  }
