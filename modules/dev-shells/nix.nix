{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        packages = [
          pkgs.alejandra
          pkgs.nixd
        ];
      };
    };
}
