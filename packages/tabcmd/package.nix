# Tableau's tabcmd from the internal Debian repo (same build as the reporttools
# image). The repo is only reachable from the work network, so CI neither
# builds nor updates it.
{
  flake,
  buildFHSEnv,
  dpkg,
  fetchurl,
  jre_headless,
  lib,
  stdenvNoCC,
}: let
  pname = "tableau-tabcmd";
  data = lib.importJSON ./hashes.json;
  inherit (data) version;
  # The .deb's own version: the first "." of `version` becomes "-".
  debVersion = let
    parts = lib.splitString "." version;
  in "${builtins.head parts}-${lib.concatStringsSep "." (builtins.tail parts)}";
  payload = stdenvNoCC.mkDerivation {
    pname = "${pname}-payload";
    inherit version;
    src = fetchurl {
      url = "https://nuget.gardacp.com/debian/gcp-debian-external/pool/debian/main/all/tableau-tabcmd-${version}/tableau-tabcmd-${version}_${debVersion}_all.deb";
      inherit (data) hash;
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
      license = flake.lib.licenses.unfree;
      platforms = lib.platforms.linux;
      mainProgram = "tabcmd";
    };
  }
