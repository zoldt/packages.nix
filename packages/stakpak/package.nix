{
  lib,
  stdenvNoCC,
  sources,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}: let
  platforms = ["x86_64-linux" "aarch64-linux"];
  source = sources."stakpak-${stdenvNoCC.hostPlatform.system}";
in
  stdenvNoCC.mkDerivation {
    pname = "stakpak";
    inherit (source) version src;

    # Upstream's Linux archives contain a single musl binary.
    sourceRoot = ".";
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 stakpak "$out/bin/stakpak"
      runHook postInstall
    '';

    doInstallCheck = stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform;
    nativeInstallCheckInputs = [versionCheckHook writableTmpDirAsHomeHook];

    meta = {
      description = "DevOps agent with an Autopilot daemon";
      homepage = "https://stakpak.dev/";
      license = lib.licenses.asl20;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      inherit platforms;
      mainProgram = "stakpak";
    };
  }
