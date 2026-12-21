{
  lib,
  stdenv,
  sources,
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
  platforms = ["x86_64-linux" "aarch64-linux"];
  source = sources."magpie-desktop-${stdenv.hostPlatform.system}";
in
  stdenv.mkDerivation {
    pname = "magpie-desktop";
    inherit (source) version src;
    icon = sources.magpie-desktop-icon.src;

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
      inherit platforms;
      mainProgram = "magpie-desktop";
    };
  }
