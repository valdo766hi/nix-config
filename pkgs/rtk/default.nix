{
  callPackage,
  lib,
}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "1.4.0";
  url = asset: "https://github.com/rtk-ai/rtk/releases/download/v${version}/${asset}";
in
  mkReleaseBinary {
    pname = "rtk";
    inherit version;
    sources = {
      x86_64-linux = {
        url = url "rtk-x86_64-unknown-linux-musl.tar.gz";
        hash = "sha256-3oS9NCZtC894t6M8lOYDYRrSnfPqz4zCTOxBFGbRQck=";
      };
      aarch64-darwin = {
        url = url "rtk-aarch64-apple-darwin.tar.gz";
        hash = "sha256-/CnASQMm8aFlKD9cq1oz9BhJ8T8bGuyfFj3KtHFccEQ=";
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
