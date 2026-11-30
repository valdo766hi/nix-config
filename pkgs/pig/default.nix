{
  callPackage,
  lib,
  stdenvNoCC,
}: let
  mkReleaseBinary = callPackage ../mk-release-binary.nix {};
  version = "0.2.0";
  archives = {
    x86_64-linux = {
      archive = "linux-amd64";
      hash = "sha256-Mt6g5pOsVR4hAJXRBQU9FosXBUqDF/QQ1USh2+vFSMU=";
    };
    aarch64-darwin = {
      archive = "darwin-arm64";
      hash = "sha256-ho2Zf8DvfyW+QPF5lP3dKcZU1EcdxSJkzz/iY68wXGs=";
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
