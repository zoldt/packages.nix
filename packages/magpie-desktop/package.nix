{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeDesktopItem,
  copyDesktopItems,
  wayland,
  gtk3,
  glib,
  gdk-pixbuf,
  fontconfig,
  libX11,
  webkitgtk_4_1,
  libsoup_3,
}: let
  data = lib.importJSON ./hashes.json;
  platforms = {
    x86_64-linux = "amd64";
    aarch64-linux = "arm64";
  };
  inherit (stdenv.hostPlatform) system;
in
  stdenv.mkDerivation {
    pname = "magpie-desktop";
    inherit (data) version;

    src = fetchurl {
      url = "https://usemagpie.ai/files/v${data.version}/magpie-linux-${platforms.${system}}";
      hash = data.hashes.${system};
    };
    icon = fetchurl {
      url = "https://raw.githubusercontent.com/yetone/magpie/v${data.version}/site/public/img/icon-256.png";
      hash = data.icon;
    };

    dontUnpack = true;
    nativeBuildInputs = [autoPatchelfHook wrapGAppsHook3 copyDesktopItems];
    buildInputs = [wayland gtk3 glib gdk-pixbuf fontconfig libX11 webkitgtk_4_1 libsoup_3];
    desktopItems = [
      (makeDesktopItem {
        name = "magpie";
        desktopName = "Magpie";
        exec = "magpie-desktop";
        icon = "magpie";
        categories = ["Utility"];
      })
    ];
    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/bin/magpie-desktop"
      install -Dm644 "$icon" "$out/share/icons/hicolor/256x256/apps/magpie.png"
      runHook postInstall
    '';

    meta = {
      description = "Magpie desktop app";
      homepage = "https://github.com/yetone/magpie";
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = builtins.attrNames platforms;
      mainProgram = "magpie-desktop";
    };
  }
