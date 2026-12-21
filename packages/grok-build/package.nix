# Grok Build's unified CLI (formerly the Cursor CLI): one static binary,
# agent-host, that picks its role from argv[0]. `grok` and `agent` are the TUI;
# they start the agent-host daemon on demand. nixpkgs' grok-build is the older
# cli/stable build. The desktop app is ../grok-build-desktop.
{
  lib,
  flake,
  stdenvNoCC,
  sources,
  makeWrapper,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}: let
  platforms = ["x86_64-linux" "aarch64-linux"];
  source = sources."grok-build-${stdenvNoCC.hostPlatform.system}";
  # The names upstream's installer links to agent-host.
  names = ["grok" "agent" "agent-host" "cursor-agent"];
in
  stdenvNoCC.mkDerivation {
    pname = "grok-build";
    inherit (source) version src;

    dontUnpack = true;
    dontStrip = true;
    nativeBuildInputs = [makeWrapper];

    # Self-updates would write into ~/.grok and shadow this package.
    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/libexec/grok-build/agent-host"
      for name in ${lib.escapeShellArgs names}; do
        makeWrapper "$out/libexec/grok-build/agent-host" "$out/bin/$name" \
          --argv0 "$name" \
          --set GROK_DISABLE_AUTOUPDATER 1
      done
      runHook postInstall
    '';

    doInstallCheck = true;
    nativeInstallCheckInputs = [versionCheckHook writableTmpDirAsHomeHook];
    versionCheckProgram = "${placeholder "out"}/bin/grok";

    meta = {
      description = "Grok Build, xAI's coding agent CLI (formerly the Cursor CLI)";
      homepage = "https://x.ai/cli";
      license = flake.lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      inherit platforms;
      mainProgram = "grok";
    };
  }
