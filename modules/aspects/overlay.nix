{ config, ... }:
{
  # Stubbed empty overlay until custom non-AI packages are added under packages/<name>/.
  flake.overlays.default = _final: _prev: { };

  # Standard NixOS module (single source of truth) applying overlays.default.
  flake.nixosModules.overlay = {
    nixpkgs.overlays = [ config.flake.overlays.default ];
  };

  # Thin Den wrapper importing nixosModules.overlay on NixOS hosts.
  packages.overlay = {
    description = "Apply the packages.nix nixpkgs overlay on NixOS hosts";
    nixos.imports = [ config.flake.nixosModules.overlay ];
  };
}
