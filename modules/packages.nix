{ ... }:
let
  mkPackages = final: {
    hello-custom = final.callPackage ../packages/hello-custom { };
  };

  # Defined once here rather than referencing `self.overlays.default` inside the
  # Den aspect, avoiding re-entering `self.outputs` during evaluation.
  overlay = final: _prev: mkPackages final;
in
{
  # Pure system-independent flake output.
  flake.overlays.default = overlay;

  # Apply only on `nixos`: consumers using `home-manager.useGlobalPkgs = true`
  # inherit `pkgs` from NixOS and must not configure `nixpkgs.overlays` in HM.
  packages.overlay = {
    description = "Apply custom non-AI packages overlay on NixOS hosts";
    nixos.nixpkgs.overlays = [ overlay ];
  };

  perSystem =
    { pkgs, ... }:
    {
      packages = mkPackages pkgs;
    };
}
