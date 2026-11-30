{
  fetchzip,
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "helix-mono";
  version = "1.0";

  src = fetchzip {
    url = "https://github.com/HelixDB/helix-mono/releases/download/v${finalAttrs.version}/HelixMono-${finalAttrs.version}.zip";
    hash = "sha256-2Qp3E3cuVFTiUdAGGlrS8BfibGXW0J1DkNwG53nFvP8=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/share/fonts/truetype" ttf/*.ttf
    install -Dm644 OFL.txt "$out/share/licenses/helix-mono/OFL.txt"
    runHook postInstall
  '';

  meta = {
    description = "Monospace typeface for code, data and interfaces";
    homepage = "https://github.com/HelixDB/helix-mono";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
