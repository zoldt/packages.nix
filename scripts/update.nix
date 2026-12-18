# `nix run .#update`: scripts/update.py with its tools. Uses the caller's nix.
{
  lib,
  writeShellApplication,
  python3,
  nvfetcher,
  nix-update,
  curl,
  jq,
  git,
}:
writeShellApplication {
  name = "update";
  # curl and jq: nvfetcher.toml's src.cmd version checks.
  runtimeInputs = [nvfetcher nix-update curl jq git];
  text = ''
    exec ${lib.getExe python3} ${./update.py} "$@"
  '';
}
