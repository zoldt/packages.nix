# Zoom's VDI plugin, linked into ../citrix-workspace-vdi: Zoom's audio and
# video run on this machine instead of through the remote desktop. Zoom
# publishes no version feed for the Linux plugin, so updates are by hand: set
# version and hash below from
# https://support.zoom.com/hc/en/article?id=zm_kb&sysparm_article=KB0063810.
{
  lib,
  flake,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  buildFHSEnv,
  autoPatchelfHook,
  glib,
  libx11,
  libxext,
  libxcb,
}: let
  version = "7.2.10.27220";
  # The .deb is named for the first three parts of the version.
  shortVersion = lib.concatStringsSep "." (lib.take 3 (lib.splitString "." version));
  unpacked = stdenvNoCC.mkDerivation {
    pname = "zoom-vdi-unpacked";
    inherit version;
    src = fetchurl {
      url = "https://cdn.zoom.us/prod/vdi/${version}/zoomvdi-universal-plugin-ubuntu_${shortVersion}.deb";
      hash = "sha256-RsXvxUCP+v0AbuyDP0UUk6kcb1J95LwxNjgFeqzqM7E=";
    };
    nativeBuildInputs = [dpkg];
    dontUnpack = true;
    dontFixup = true;
    installPhase = ''dpkg-deb -x "$src" "$out"'';
  };
  # Like nixpkgs' Zoom package, keep the vendor Qt bundle inside an FHS runtime.
  runtime = buildFHSEnv {
    name = "zoom-vdi";
    targetPkgs = p:
      with p; [
        alsa-lib
        atk
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        glib
        gtk3
        libGL
        libGLU
        libdrm
        libgbm
        libkrb5
        libpulseaudio
        libsm
        libice
        libx11
        libxext
        libxv
        libxfixes
        libxi
        libxrender
        libxrandr
        libxtst
        libxkbcommon
        libxcb
        libxcb-util
        libxcb-cursor
        libxcb-image
        libxcb-keysyms
        libxcb-render-util
        libxcb-wm
        nss
        nspr
        pango
        stdenv.cc.cc.lib
        udev
        wayland
        zlib
        zstd
      ];
    extraBwrapArgs = ["--ro-bind ${unpacked}/usr/lib/zoomvdi-universal-plugin /usr/lib/zoomvdi-universal-plugin"];
    extraPreBwrapCmds = "unset QT_PLUGIN_PATH";
    profile = ''
      export LD_LIBRARY_PATH="/usr/lib/zoomvdi-universal-plugin/Qt/lib:/usr/lib/zoomvdi-universal-plugin''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';
    runScript = "/usr/lib/zoomvdi-universal-plugin/zoom";
  };
in
  stdenv.mkDerivation {
    pname = "zoom-vdi-universal-plugin";
    inherit (unpacked) version;
    dontUnpack = true;
    nativeBuildInputs = [autoPatchelfHook];
    buildInputs = [glib libx11 libxext libxcb stdenv.cc.cc.lib];
    installPhase = ''
      mkdir -p "$out/lib" "$out/etc/zoomvdi"
      cp ${unpacked}/usr/lib/zoomvdi-universal-plugin/libZoomPlugin.so "$out/lib/"
      cp ${unpacked}/etc/zoomvdi/ZoomMedia.ini "$out/etc/zoomvdi/"
      chmod u+w "$out/etc/zoomvdi/ZoomMedia.ini"
      substituteInPlace "$out/etc/zoomvdi/ZoomMedia.ini" \
        --replace-fail $'\nPATH=/usr/lib/zoomvdi-universal-plugin/' $'\nPATH=${runtime}/bin/' \
        --replace-fail $'\nBIN=zoom' $'\nBIN=zoom-vdi'
      grep -q '^PATH=${runtime}/bin/' "$out/etc/zoomvdi/ZoomMedia.ini"
      grep -q '^LD_LIBRARY_PATH=/usr/lib/zoomvdi-universal-plugin/Qt/lib/' "$out/etc/zoomvdi/ZoomMedia.ini"
    '';
    meta = {
      description = "Zoom universal VDI plugin with an isolated vendor runtime";
      homepage = "https://support.zoom.com/hc/en/article?id=zm_kb&sysparm_article=KB0063810";
      license = flake.lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
    };
  }
