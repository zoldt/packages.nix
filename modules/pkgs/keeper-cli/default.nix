{
  pyproject-build-systems,
  pyproject-nix,
  uv2nix,
  ...
}: let
  keeper = final: final.callPackage ./_package.nix {inherit uv2nix pyproject-nix pyproject-build-systems;};
in {
  overlayPackages = {
    keeper-commander = final: (keeper final).keeper-commander;
    keeper-secrets-manager-cli = final: (keeper final).keeper-secrets-manager-cli;
  };
}
