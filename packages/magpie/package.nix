# The magpie CLI. `magpie serve` is the gateway daemon (see module.nix); the
# desktop app is ../magpie-desktop.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}: let
  data = lib.importJSON ./hashes.json;
  platforms = {
    x86_64-linux = "amd64";
    aarch64-linux = "arm64";
  };
  inherit (stdenv.hostPlatform) system;
in
  stdenv.mkDerivation {
    pname = "magpie";
    inherit (data) version;

    src = fetchurl {
      url = "https://usemagpie.ai/files/v${data.version}/magpie-cli-linux-${platforms.${system}}";
      hash = data.hashes.${system};
    };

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
      platforms = builtins.attrNames platforms;
      mainProgram = "magpie";
    };
  }
