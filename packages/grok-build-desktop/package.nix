# The Grok Build desktop app (formerly Cursor), built the way nixpkgs builds
# code-cursor. Its agent features run the CLI, ../grok-build.
{
  lib,
  flake,
  stdenv,
  buildVscode,
  fetchurl,
  appimageTools,
  commandLineArgs ? "",
}: let
  data = lib.importJSON ./hashes.json;
  platforms = {
    x86_64-linux = {
      dir = "x64";
      arch = "x86_64";
    };
    aarch64-linux = {
      dir = "arm64";
      arch = "aarch64";
    };
  };
  inherit (stdenv.hostPlatform) system;
  platform = platforms.${system};
  pname = "grok-build-desktop";
  inherit (data) version;
in
  (buildVscode {
    inherit pname version commandLineArgs;
    # Only picks buildVscode's ripgrep path, which this app does not use (see
    # prePatch). The app itself reports vscode 1.150.
    vscodeVersion = "1.121.0";
    useVSCodeRipgrep = true;

    executableName = "cursor";
    longName = "Grok Build";
    shortName = "cursor";
    libraryName = "cursor";
    # Also names the URL scheme: the app still signs in through cursor://.
    iconName = "cursor";

    src = appimageTools.extract {
      inherit pname version;
      src = fetchurl {
        url = "https://downloads.cursor.com/production/${data.commit}/linux/${platform.dir}/Cursor-${version}-${platform.arch}.AppImage";
        hash = data.hashes.${system};
      };
    };
    sourceRoot = "${pname}-${version}-extracted/usr/share/cursor";

    tests = {};
    # Updated by nix run .#update (nvfetcher.toml).
    updateScript = null;
    # Cursor's launcher resolves its own VSCODE_PATH.
    patchVSCodePath = false;

    meta = {
      description = "Grok Build desktop app (formerly Cursor)";
      homepage = "https://grok.com/product/build";
      license = flake.lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = builtins.attrNames platforms;
      mainProgram = "grok-build";
    };
  }).overrideAttrs (old: {
    # musl-only node modules are never loaded on glibc.
    autoPatchelfIgnoreMissingDeps = (old.autoPatchelfIgnoreMissingDeps or []) ++ ["libc.musl-*.so.*"];

    # The app ships its own ripgrep build (@cursor/ripgrep-linux-*), which it
    # keeps. buildVscode only knows @vscode/ripgrep and chmods it, so give it a
    # placeholder there and drop it afterwards.
    prePatch =
      (old.prePatch or "")
      + ''
        mkdir -p resources/app/node_modules/@vscode/ripgrep/bin
        touch resources/app/node_modules/@vscode/ripgrep/bin/rg
      '';
    postPatch =
      (old.postPatch or "")
      + ''
        rm -r resources/app/node_modules/@vscode/ripgrep
      '';

    postInstall =
      (old.postInstall or "")
      + ''
        ln -s cursor "$out/bin/grok-build"
        install -Dm644 ../mime/packages/cursor-workspace.xml -t "$out/share/mime/packages"
        rm -f "$out/lib/cursor/resources/appimageupdatetool.AppImage"
      '';
    preFixup =
      (old.preFixup or "")
      + ''
        sed -i '0,/^MimeType=/s//MimeType=application\/x-cursor-workspace;/' "$out/share/applications/cursor.desktop"
      '';
  })
