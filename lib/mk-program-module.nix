# A module that installs one package, usable from NixOS (system-wide) and
# home-manager (the user's profile): `programs.<name>.{enable,package}`.
{self}: {
  name,
  description ? name,
}: {
  config,
  lib,
  options,
  pkgs,
  ...
}: let
  cfg = config.programs.${name};
in {
  options.programs.${name} = {
    enable = lib.mkEnableOption description;
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.${name};
      defaultText = lib.literalExpression "packages.nix.packages.\${pkgs.stdenv.hostPlatform.system}.${name}";
      description = "The ${name} package to install.";
    };
  };

  config = lib.mkIf cfg.enable (
    if options ? home
    then {home.packages = [cfg.package];}
    else {environment.systemPackages = [cfg.package];}
  );
}
