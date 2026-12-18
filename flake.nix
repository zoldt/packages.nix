{
  description = "Packages missing from nixpkgs and llm-agents.nix, with NixOS and home-manager modules";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    # Module checks only.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # CI: workflows are generated from ci/ by actions.nix; the updater runs
    # nvfetcher (versions, sources) and nix-update (dependency hashes).
    actions-nix = {
      url = "github:nialov/actions.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-update = {
      url = "github:Mic92/nix-update";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvfetcher = {
      url = "github:berberman/nvfetcher";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    ...
  }: let
    inherit (nixpkgs) lib;

    systems = ["x86_64-linux" "aarch64-linux"];
    eachSystem = lib.genAttrs systems;
    pkgsFor = eachSystem (system: nixpkgs.legacyPackages.${system});

    packageNames = builtins.attrNames (
      lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./packages)
    );

    # Every package under packages/, built against the given package set. Each
    # package.nix is called from a scope holding the other packages too, plus
    # `flake` for `flake.lib.licenses`.
    mkPackagesFor = pkgs: let
      scope = lib.makeScope pkgs.newScope (
        scope:
          {flake = self;}
          // lib.genAttrs packageNames (name: scope.callPackage ./packages/${name}/package.nix {})
      );
    in
      lib.genAttrs packageNames (name: scope.${name});

    allPackages = eachSystem (system: mkPackagesFor pkgsFor.${system});

    # Only expose the packages that build on the given platform.
    available = system: pkg:
      lib.meta.availableOn pkgsFor.${system}.stdenv.hostPlatform pkg && !(pkg.meta.broken or false);

    packages = eachSystem (system: lib.filterAttrs (_: available system) allPackages.${system});

    # packages/<name>/module.nix works as a NixOS and a home-manager module.
    mkProgramModule = import ./lib/mk-program-module.nix {inherit self;};
    modules = lib.genAttrs packageNames (
      name: import ./packages/${name}/module.nix {inherit self mkProgramModule;}
    );
    withDefault = modules: modules // {default.imports = builtins.attrValues modules;};

    ci = eachSystem (system: inputs.actions-nix.lib.evalModule pkgsFor.${system} ./ci);
  in {
    lib = import ./lib {inherit inputs;};

    inherit packages;

    # Builds against the consumer's nixpkgs.
    overlays.default = final: _prev: mkPackagesFor final;

    nixosModules = withDefault modules;
    homeModules = withDefault modules;

    apps = eachSystem (system: {
      update = {
        type = "app";
        program = lib.getExe (pkgsFor.${system}.callPackage ./scripts/update.nix {
          nvfetcher = inputs.nvfetcher.packages.${system}.default;
          nix-update = inputs.nix-update.packages.${system}.default;
        });
        meta.description = "Update package versions and hashes";
      };
      render-workflows = {
        type = "app";
        program = lib.getExe ci.${system}.config.build.renderWorkflows;
        meta.description = "Write .github/workflows from ci/";
      };
    });

    formatter = eachSystem (system: pkgsFor.${system}.alejandra);

    checks = eachSystem (
      system: let
        pkgs = pkgsFor.${system};
      in
        lib.mapAttrs' (name: lib.nameValuePair "pkgs-${name}") (
          # Sources CI cannot fetch: tabcmd's is only reachable from the work
          # network, Citrix's is behind a login (passthru.mirrorFiles).
          builtins.removeAttrs packages.${system} ["tabcmd" "citrix-workspace-vdi"]
        )
        // {
          workflows = ci.${system}.config.build.check self;

          formatting = pkgs.runCommandLocal "formatting" {} ''
            ${lib.getExe pkgs.alejandra} --check ${self} && touch $out
          '';

          modules = import ./checks/modules.nix {
            inherit inputs pkgs system;
            modules = withDefault modules;
            enable = builtins.attrNames packages.${system};
          };
        }
    );
  };
}
