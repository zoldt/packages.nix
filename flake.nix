{
  description = "Packages missing from nixpkgs and llm-agents.nix, with NixOS and home-manager modules";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    # Module checks only.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # CI: workflows are generated from ci/ by actions.nix; nvfetcher
    # (nvfetcher.toml, in the dev shell) keeps _sources/ current.
    actions-nix = {
      url = "github:nialov/actions.nix";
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
    # `flake` for `flake.lib.licenses` and `sources`, nvfetcher's output.
    mkPackagesFor = pkgs: let
      scope = lib.makeScope pkgs.newScope (
        scope:
          {
            flake = self;
            sources = scope.callPackage ./_sources/generated.nix {};
          }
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

    ci = eachSystem (system:
      inputs.actions-nix.lib.evalModule pkgsFor.${system} {
        imports = [./ci];
        # Packages whose source CI cannot fetch (passthru.mirrorFile); the CI
        # workflow opens an issue to put each new file on the NAS.
        _module.args.mirrored = builtins.attrNames (
          lib.filterAttrs (_: p: p ? mirrorFile) packages.x86_64-linux
        );
      });
  in {
    lib = import ./lib {inherit inputs;};

    inherit packages;

    # Builds against the consumer's nixpkgs.
    overlays.default = final: _prev: mkPackagesFor final;

    nixosModules = withDefault modules;
    homeModules = withDefault modules;

    apps = eachSystem (system: {
      render-workflows = {
        type = "app";
        program = lib.getExe ci.${system}.config.build.renderWorkflows;
        meta.description = "Write .github/workflows from ci/";
      };
    });

    # nvfetcher, and the curl and jq its src.cmd entries call. Its cargo_lock
    # extraction imports <nixpkgs>, so that is this flake's nixpkgs.
    devShells = eachSystem (system: {
      default = pkgsFor.${system}.mkShellNoCC {
        env.NIX_PATH = "nixpkgs=${nixpkgs}";
        packages = [
          inputs.nvfetcher.packages.${system}.default
          pkgsFor.${system}.curl
          pkgsFor.${system}.jq
        ];
      };
    });

    # alejandra, leaving nvfetcher's _sources/ as nvfetcher writes it.
    formatter = eachSystem (system:
      pkgsFor.${system}.writeShellApplication {
        name = "fmt";
        text = ''exec ${lib.getExe pkgsFor.${system}.alejandra} --exclude ./_sources "''${@:-.}"'';
      });

    checks = eachSystem (
      system: let
        pkgs = pkgsFor.${system};
      in
        lib.mapAttrs' (name: lib.nameValuePair "pkgs-${name}") (
          # Citrix's source is behind a login (passthru.mirrorFile).
          builtins.removeAttrs packages.${system} ["citrix-workspace-vdi"]
        )
        // {
          workflows = ci.${system}.config.build.check self;

          formatting = pkgs.runCommandLocal "formatting" {} ''
            cd ${self}
            ${lib.getExe pkgs.alejandra} --check --exclude ./_sources . && touch $out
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
