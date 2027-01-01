{ ... }:
{
  packages.direnv = {
    description = "Enable direnv and nix-direnv on NixOS hosts and their hosted users";

    nixos.programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    # Host-included aspects deliver Home Manager config to hosted users via
    # `provides.to-users`; top-level `homeManager` is ignored at host scope.
    provides.to-users.homeManager.programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
