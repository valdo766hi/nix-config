{
  callPackage,
  lib,
  stdenvNoCC,
}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.9.5";
  archives = {
    x86_64-linux = {
      archive = "linux-amd64";
      hash = "sha256-BSmm3fcqINE8gT34zfyvtmZAI4w78i0cR5zw8wKpdf0=";
    };
    aarch64-darwin = {
      archive = "darwin-arm64";
      hash = "sha256-3g08+OpVzB+bSEUo2663UemOEpQQ1uMxkfqnaMWe9IA=";
    };
  };
  archive = (archives.${stdenvNoCC.hostPlatform.system} or {}).archive or "";
in
  mkReleaseBinary {
    pname = "pig";
    inherit version;
    sources =
      lib.mapAttrs (_: s: {
        url = "https://github.com/MichaelKinsy/PiG/releases/download/v${version}/pig-${version}-${s.archive}.tar.gz";
        inherit (s) hash;
      })
      archives;
    installCmd = ''
      tar -xOzf "$src" "pig-${version}-${archive}/pig" > "$out/bin/pig"
      chmod +x "$out/bin/pig"
    '';
    meta = {
      description = "PiG (Pi in Go) coding agent";
      homepage = "https://pi-in-go.dev";
      license = lib.licenses.mit;
    };
  }
