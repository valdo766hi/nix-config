{callPackage}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.29.24";
  url = asset: "https://github.com/backnotprop/plannotator/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "plannotator";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "plannotator-linux-x64";
        hash = "sha256-h+gSvSbXWLuRnR4yVcqpmClcW1/vZJUZ+ZAI4QX6DmI=";
      };
      aarch64-darwin = {
        url = url "plannotator-darwin-arm64";
        hash = "sha256-lX4+lmBDHJG8zGu7vyzNbiWvpnVHFz5p/xuTnbU+45w=";
      };
    };
    meta = {
      description = "Interactive plan review tool for coding agents";
      homepage = "https://github.com/backnotprop/plannotator";
    };
  }
