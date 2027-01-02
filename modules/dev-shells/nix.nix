{ inputs, ... }:
{
  flake-file.inputs.dev.url = "github:zoldt/dev.nix";

  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      # Inherit Trent's nvf Neovim, nixd, nixfmt, and nixfmt-tree from zoldt/dev.nix.
      devShells.nix = pkgs.mkShell {
        inputsFrom = [ inputs.dev.devShells.${system}.nix ];
      };
      devShells.default = config.devShells.nix;
    };
}
