# Tableau's tabcmd from the internal Debian repo (same build as the reporttools image).
{
  buildFHSEnv,
  dpkg,
  fetchurl,
  jre_headless,
  lib,
  stdenvNoCC,
}: let
  pname = "tableau-tabcmd";
  version = "20231.24.1014.1027";
  payload = stdenvNoCC.mkDerivation {
    pname = "${pname}-payload";
    inherit version;
    src = fetchurl {
      url = "https://nuget.gardacp.com/debian/gcp-debian-external/pool/debian/main/all/tableau-tabcmd-${version}/tableau-tabcmd-${version}_20231-24.1014.1027_all.deb";
      hash = "sha256-8YLHu31qLGBOnJy5KVNQTTVyc/PIdRjlLvdGR9t2lJM=";
    };
    nativeBuildInputs = [dpkg];
    dontUnpack = true;
    dontFixup = true;
    installPhase = ''
      mkdir -p "$out"
      dpkg-deb -x "$src" "$out"
    '';
  };
in
  buildFHSEnv {
    inherit pname version;
    executableName = "tabcmd";
    targetPkgs = _pkgs: [jre_headless];
    profile = ''
      export TABCMD_CACERTS="${jre_headless}/lib/openjdk/lib/security/cacerts"
    '';
    runScript = "${payload}/opt/tableau/tabcmd/bin/tabcmd";
    meta = {
      description = "Tableau command-line utility";
      homepage = "https://www.tableau.com/";
      license = lib.licenses.unfree;
      platforms = lib.platforms.linux;
      mainProgram = "tabcmd";
    };
  }
