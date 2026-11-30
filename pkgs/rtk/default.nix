{
  callPackage,
  lib,
}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.51.0";
  url = asset: "https://github.com/rtk-ai/rtk/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "rtk";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "rtk-x86_64-unknown-linux-musl.tar.gz";
        hash = "sha256-UCjTsZqPCZDTD+yfuwfjJ4K8VpjmGPsYYarYqcy6TrU=";
      };
      aarch64-darwin = {
        url = url "rtk-aarch64-apple-darwin.tar.gz";
        hash = "sha256-iBfYtxr8AqyL8G6yS8xBwwZZKrc1to6P7p2xug3ny1k=";
      };
    };
    installCmd = ''
      tar -xzf "$src" -C "$out/bin"
      chmod +x "$out/bin/rtk"
    '';
    meta = {
      description = "CLI proxy that reduces LLM token consumption on common dev commands";
      homepage = "https://github.com/rtk-ai/rtk";
      license = lib.licenses.asl20;
    };
  }
