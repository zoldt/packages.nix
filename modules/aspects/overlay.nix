{ config, ... }:
{
  flake.overlays.default = _final: _prev: { };

  # Single source of truth for applying `overlays.default`; `key` deduplicates
  # repeated imports across direct NixOS imports and `denful.packages.overlay`.
  flake.nixosModules.overlay = {
    key = "packages.nix#nixosModules.overlay";
    nixpkgs.overlays = [ config.flake.overlays.default ];
  };

  # Thin Den wrapper targeting NixOS hosts only (consumers use
  # `home-manager.useGlobalPkgs = true`).
  packages.overlay = {
    description = "Apply the packages.nix nixpkgs overlay on NixOS hosts";
    nixos.imports = [ config.flake.nixosModules.overlay ];
  };
}
