{ inputs, ... }:
{
  imports = [
    (inputs.flake-file.flakeModules.dendritic or { })
    (inputs.den.flakeModules.dendritic or { })
    # Publish `den.ful.packages` as `flake.denful.packages` and bind top-level `packages`.
    (inputs.den.namespace "packages" true)
  ];

  flake-file = {
    description = "Custom non-AI packages and reusable NixOS / Home Manager modules";
    inputs = {
      den.url = "github:denful/den";
      flake-file.url = "github:denful/flake-file";
      import-tree.url = "github:denful/import-tree";
      nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    };
  };

  perSystem =
    { pkgs, ... }:
    {
      # RFC 166 nixfmt across the repo via `nix fmt`.
      # `flake-file.formatter` keeps its built-in `pkgs: pkgs.nixfmt` default.
      formatter = pkgs.nixfmt-tree;
    };
}
