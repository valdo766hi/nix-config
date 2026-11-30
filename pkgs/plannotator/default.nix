{callPackage}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.27.19";
  url = asset: "https://github.com/backnotprop/plannotator/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "plannotator";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "plannotator-linux-x64";
        hash = "sha256-eEeDBiIdD/LEdGy4qqA+gSTuMNLHkCGROpIM8t04dO4=";
      };
      aarch64-darwin = {
        url = url "plannotator-darwin-arm64";
        hash = "sha256-AjuEKevn1agh+Giv0y0TMaQAvIJ6/YwVptmYxvJfwkA=";
      };
    };
    meta = {
      description = "Interactive plan review tool for coding agents";
      homepage = "https://github.com/backnotprop/plannotator";
    };
  }
