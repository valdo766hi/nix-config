{callPackage}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.29.38";
  url = asset: "https://github.com/backnotprop/plannotator/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "plannotator";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "plannotator-linux-x64";
        hash = "sha256-xpBjLH9cZ0ftacefmLkRzgDfIEtQAl5WwD21oim3jmQ=";
      };
      aarch64-darwin = {
        url = url "plannotator-darwin-arm64";
        hash = "sha256-qIWY8LxgTmuOTzV/1XHyqxm1U0f/L5948oV6Phcu6LQ=";
      };
    };
    meta = {
      description = "Interactive plan review tool for coding agents";
      homepage = "https://github.com/backnotprop/plannotator";
    };
  }
