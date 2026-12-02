{
  alsa-lib,
  autoPatchelfHook,
  fetchurl,
  lib,
  stdenv,
}: let
  version = "0.20.0";
  sources = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      hash = "sha256-uR2ZHkgMNS3hrEM5PgF5Cfz48eRtzRZzwhl/xiFJ9Zo=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-PY5hlfOe1kdDNSIrQU+FK1NHv4U0d6BU1oNcKthuYxU=";
    };
  };
  source =
    sources.${stdenv.hostPlatform.system}
    or (throw "leaf is not packaged for ${stdenv.hostPlatform.system} in this repository");
in
  stdenv.mkDerivation {
    pname = "leaf";
    inherit version;

    src = fetchurl {
      url = "https://github.com/DeepanshuMishraa/leaf/releases/download/v${version}/leaf-${source.target}.tar.gz";
      inherit (source) hash;
    };

    sourceRoot = ".";
    dontStrip = true;

    nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [autoPatchelfHook];
    buildInputs = lib.optionals stdenv.hostPlatform.isLinux [alsa-lib stdenv.cc.cc.lib];

    installPhase = ''
      runHook preInstall
      install -Dm755 leaf "$out/bin/leaf"
      runHook postInstall
    '';

    meta = {
      description = "Read PDFs, markdown files and web articles in the terminal";
      homepage = "https://github.com/DeepanshuMishraa/leaf";
      license = lib.licenses.mit;
      mainProgram = "leaf";
      platforms = builtins.attrNames sources;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
