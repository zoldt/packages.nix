# The Grok Build desktop app (formerly Cursor), built the way nixpkgs builds
# code-cursor. Its agent features run the CLI, ../grok-build.
{
  lib,
  flake,
  stdenv,
  buildVscode,
  sources,
  appimageTools,
  commandLineArgs ? "",
}: let
  platforms = ["x86_64-linux" "aarch64-linux"];
  source = sources."grok-build-desktop-${stdenv.hostPlatform.system}";
  pname = "grok-build-desktop";
  # nvfetcher's version is the download path,
  # <commit>/linux/<dir>/Cursor-<version>-<arch>.AppImage.
  version = builtins.elemAt (builtins.match ".*/Cursor-([0-9.]+)-[^/]*" source.version) 0;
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
      inherit (source) src;
    };
    sourceRoot = "${pname}-${version}-extracted/usr/share/cursor";

    tests = {};
    # Updated by nvfetcher (nvfetcher.toml).
    updateScript = null;
    # Cursor's launcher resolves its own VSCODE_PATH.
    patchVSCodePath = false;

    meta = {
      description = "Grok Build desktop app (formerly Cursor)";
      homepage = "https://grok.com/product/build";
      license = flake.lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      inherit platforms;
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
