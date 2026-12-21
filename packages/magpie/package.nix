# The magpie CLI. `magpie serve` is the gateway daemon (see module.nix); the
# desktop app is ../magpie-desktop.
{
  lib,
  stdenv,
  sources,
  autoPatchelfHook,
}: let
  platforms = ["x86_64-linux" "aarch64-linux"];
  source = sources."magpie-${stdenv.hostPlatform.system}";
in
  stdenv.mkDerivation {
    pname = "magpie";
    inherit (source) version src;

    dontUnpack = true;
    nativeBuildInputs = [autoPatchelfHook];
    buildInputs = [stdenv.cc.cc.lib];
    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/bin/magpie"
      runHook postInstall
    '';

    meta = {
      description = "Model gateway for coding agents (CLI and gateway daemon)";
      homepage = "https://github.com/yetone/magpie";
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      inherit platforms;
      mainProgram = "magpie";
    };
  }
