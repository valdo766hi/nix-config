{
  fetchurl,
  lib,
  stdenvNoCC,
}: {
  pname,
  version,
  sources,
  installCmd ? ''install -Dm755 "$src" "$out/bin/${pname}"'',
  meta ? {},
}: let
  source =
    sources.${stdenvNoCC.hostPlatform.system}
    or (throw "${pname} is not packaged for ${stdenvNoCC.hostPlatform.system} in this repository");
in
  stdenvNoCC.mkDerivation {
    inherit pname version;

    src = fetchurl {
      inherit (source) url hash;
    };

    dontUnpack = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin"
      ${installCmd}
      runHook postInstall
    '';

    meta =
      {
        mainProgram = pname;
        platforms = builtins.attrNames sources;
        sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      }
      // meta;
  }
