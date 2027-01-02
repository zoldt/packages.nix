# Reusable NixOS and Home Manager feature modules (single source of truth) and
# thin `denful.packages.<feature>` Den aspect wrappers.
#
# When adding a reusable `<feature>`:
# 1. Declare typed `options.packages.<feature>.enable` (and any backend-agnostic
#    secret-source submodule `{ file; env; command; }` — never `sops-nix`) in
#    `flake.nixosModules.default` / `flake.homeModules.default`.
# 2. Add a thin `packages.<feature>` aspect that imports the corresponding
#    module and sets `packages.<feature>.enable = true` (delivering Home Manager
#    config at both top-level `homeManager` and `provides.to-users.homeManager`).
{
  flake.nixosModules.default = {
    key = "packages.nix#nixosModules.default";
  };

  flake.homeModules.default = {
    key = "packages.nix#homeModules.default";
  };
}
