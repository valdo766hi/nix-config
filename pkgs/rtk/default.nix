{
  callPackage,
  lib,
}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "1.3.0";
  url = asset: "https://github.com/rtk-ai/rtk/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "rtk";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "rtk-x86_64-unknown-linux-musl.tar.gz";
        hash = "sha256-ze+EExEVkmoanEKqTsJM2t+sQw11f5BCTTwHh2qoMWM=";
      };
      aarch64-darwin = {
        url = url "rtk-aarch64-apple-darwin.tar.gz";
        hash = "sha256-+BXt5NGSlBUPtNXNa+M3ogB6xiG40/Zp9cnc55lu8TQ=";
      };
    };
    installCmd = ''
      tar -xzf "$src" -C "$out/bin" rtk
      chmod +x "$out/bin/rtk"
    '';
    meta = {
      description = "CLI proxy that reduces LLM token consumption on common dev commands";
      homepage = "https://github.com/rtk-ai/rtk";
      license = [lib.licenses.asl20 lib.licenses.bsl11];
    };
  }
