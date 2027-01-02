{ lib, ... }:
{
  # Upstream flake-parts declares flake.nixosModules and flake.overlays, while
  # flake.homeModules normally comes from home-manager's flakeModule. Declare it
  # here as deferredModule so multiple modules/aspects/*.nix files can
  # contribute to homeModules.default without adding home-manager as an input.
  options.flake.homeModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = { };
    description = "Home Manager modules.";
  };

  config = {
    # Shared Den entity schema stub, imported into den.schema.conf by consumers.
    packages.schema.conf = { };

    # Single-source-of-truth reusable module stubs so consumers (such as
    # zoldt/zen) can import them immediately without defensive shims.
    # Feature modules under modules/aspects/<feature>.nix extend these with
    # typed packages.<feature>.* options and thin denful.packages.<feature>
    # wrappers (top-level `nixos` for NixOS; top-level `homeManager` plus
    # `provides.to-users.homeManager` for Home Manager).
    flake.nixosModules.default = { };
    flake.homeModules.default = { };
  };
}
