# Bootstrap flake.nix — regenerate with `nix run .#write-flake` so `check-flake-file` passes.
{
  description = "Custom non-AI packages and reusable NixOS / Home Manager modules";

  inputs = {
    den.url = "github:denful/den";
    dev.url = "github:zoldt/dev.nix";
    flake-file.url = "github:denful/flake-file";
    flake-parts = {
      inputs.nixpkgs-lib.follows = "nixpkgs";
      url = "github:hercules-ci/flake-parts";
    };
    import-tree.url = "github:denful/import-tree";
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
