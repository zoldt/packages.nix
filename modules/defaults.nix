{ lib, ... }:
{
  # `flake-parts` declares `flake.nixosModules` and `flake.overlays` out of the
  # box, but does not declare `flake.homeModules` (avoid adding a `home-manager`
  # input just for this option).
  options.flake.homeModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = { };
    description = "Home Manager modules exported by this flake.";
  };

  # Optional shared entity schema options imported into `den.schema.conf` by `zen`.
  config.packages.schema.conf = { };
}
