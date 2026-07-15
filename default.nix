{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  sources ? builtins.fromJSON (builtins.readFile ./sources.json),
}: let
  version = sources.version;
  system = stdenvNoCC.hostPlatform.system;
  source =
    sources.platforms.${system}
    or (throw "janitor ${version} does not provide a prebuilt archive for ${system}");
in
  stdenvNoCC.mkDerivation {
    pname = "janitor";
    inherit version;

    src = fetchurl {
      inherit (source) url;
      hash = source.hash;
    };

    strictDeps = true;
    nativeBuildInputs = lib.optionals (source.format == "zip") [unzip];

    unpackPhase = ''
      runHook preUnpack

      case "${source.format}" in
        zip)
          unzip "$src"
          ;;
        tar.gz)
          tar -xzf "$src"
          ;;
        *)
          echo "unsupported Janitor archive format: ${source.format}" >&2
          exit 1
          ;;
      esac

      cd "${source.archiveRoot}"
      runHook postUnpack
    '';

    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/bin"
      install -m755 janitor "$out/bin/janitor"

      # The release binary's bytes, including its macOS ad-hoc signature, must
      # reach the store unchanged.
      cmp janitor "$out/bin/janitor"

      runHook postInstall
    '';

    # Generic fixups may strip or rewrite the executable after the byte check.
    # The upstream archives are already release-ready, so preserve them exactly.
    dontFixup = true;

    meta = {
      description = "Deterministic process janitor for development environments";
      homepage = "https://github.com/alleneubank/janitor";
      license = lib.licenses.mit;
      mainProgram = "janitor";
      platforms = builtins.attrNames sources.platforms;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
