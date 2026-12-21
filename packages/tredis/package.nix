{
  lib,
  rustPlatform,
  sources,
  pkg-config,
  openssl,
}:
rustPlatform.buildRustPackage {
  inherit (sources.tredis) pname src;
  version = lib.removePrefix "v" sources.tredis.version;
  cargoLock = sources.tredis.cargoLock."Cargo.lock";

  nativeBuildInputs = [pkg-config];
  buildInputs = [openssl];
  env.OPENSSL_NO_VENDOR = true;

  meta = {
    description = "Terminal UI for Redis";
    homepage = "https://github.com/huseyinbabal/tredis";
    license = lib.licenses.mit;
    mainProgram = "tredis";
  };
}
