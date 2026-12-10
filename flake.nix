{
  description = "Zoldt's packages: one overlay, plus the packages and apps it provides";

  outputs = inputs: import ./outputs inputs;

  inputs = {
    # Core
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    import-tree.url = "github:denful/import-tree";
  };
}
