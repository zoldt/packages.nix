{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  openssl,
}: let
  data = lib.importJSON ./hashes.json;
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "tredis";
    inherit (data) version;

    src = fetchFromGitHub {
      owner = "huseyinbabal";
      repo = "tredis";
      tag = "v${finalAttrs.version}";
      inherit (data) hash;
    };

    inherit (data) cargoHash;

    nativeBuildInputs = [pkg-config];
    buildInputs = [openssl];
    env.OPENSSL_NO_VENDOR = true;

    meta = {
      description = "Terminal UI for Redis";
      homepage = "https://github.com/huseyinbabal/tredis";
      license = lib.licenses.mit;
      mainProgram = "tredis";
    };
  })
