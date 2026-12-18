# Evaluates every module, all enabled, as NixOS and home-manager config. Only
# evaluates: the packages themselves are built by the pkgs-* checks.
{
  inputs,
  pkgs,
  system,
  modules,
  enable,
}: let
  inherit (inputs.nixpkgs) lib;
  settings = {
    programs = lib.genAttrs enable (_: {enable = true;});
    services.magpie.enable = true;
  };

  nixos = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      modules.default
      settings
      {
        nixpkgs.hostPlatform = system;
        boot.loader.grub.enable = false;
        fileSystems."/" = {
          device = "none";
          fsType = "tmpfs";
        };
        system.stateVersion = "26.05";
      }
    ];
  };

  home = inputs.home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      modules.default
      settings
      {
        home.username = "ci";
        home.homeDirectory = "/home/ci";
        home.stateVersion = "26.05";
        # home-manager master and nixos-unstable can name different releases.
        home.enableNixpkgsReleaseCheck = false;
      }
    ];
  };

  check = name: cond:
    if cond
    then name
    else throw "module check failed: ${name}";

  results = [
    (builtins.unsafeDiscardStringContext nixos.config.system.build.toplevel.drvPath)
    (builtins.unsafeDiscardStringContext home.activationPackage.drvPath)
    (check "nixos: magpie serve" (lib.hasInfix "/bin/magpie serve" nixos.config.systemd.user.services.magpie.serviceConfig.ExecStart))
    (check "home: magpie serve" (lib.hasInfix "/bin/magpie serve" (toString home.config.systemd.user.services.magpie.Service.ExecStart)))
    (check "nixos: packages installed" (lib.all (name: lib.elem nixos.config.programs.${name}.package nixos.config.environment.systemPackages) enable))
    (check "home: packages installed" (lib.all (name: lib.elem home.config.programs.${name}.package home.config.home.packages) enable))
  ];
in
  pkgs.writeText "modules-check" (lib.concatLines results)
