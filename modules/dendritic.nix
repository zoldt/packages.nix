{ inputs, ... }:
{
  imports = [
    inputs.flake-file.flakeModules.dendritic
    inputs.den.flakeModules.dendritic
    (inputs.den.namespace "packages" true)
  ];

  flake-file = {
    description = "Custom non-AI packages and reusable NixOS / Home Manager Den aspects";
    formatter = pkgs: pkgs.alejandra;

    inputs = {
      den.url = "github:denful/den";
      flake-file.url = "github:denful/flake-file";
      nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
      nixpkgs-lib.follows = "nixpkgs";
    };
  };

  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.alejandra;
    };
}
