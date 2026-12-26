# packages.nix

Packages that are in neither nixpkgs nor
[llm-agents.nix](https://github.com/numtide/llm-agents.nix), with NixOS and
home-manager modules. The layout follows llm-agents.nix.

| Package                | What                                                                |
| ---------------------- | ------------------------------------------------------------------- |
| `magpie`               | magpie CLI; `magpie serve` is its gateway daemon                    |
| `magpie-desktop`       | Magpie desktop app                                                  |
| `grok-build`           | Grok Build's unified CLI, formerly the Cursor CLI (`grok`, `agent`) |
| `grok-build-desktop`   | Grok Build desktop app, formerly Cursor (`grok-build`)              |
| `stakpak`              | DevOps agent with an Autopilot daemon                               |
| `tredis`               | Terminal UI for Redis                                               |
| `citrix-workspace-vdi` | nixpkgs' Citrix Workspace with Zoom's VDI plugin linked in          |
| `zoom-vdi`             | Zoom's VDI plugin for Linux                                         |

nixpkgs' `grok-build` and `code-cursor` are the older Grok CLI (`cli/stable`)
and pre-rename Cursor; these track the unified CLI and the current desktop app.
Where a program has both a daemon and a desktop app, they are separate packages.

## Use

```nix
# flake inputs
packages-nix.url = "github:zoldt/packages.nix";
```

Install with the modules, as NixOS or home-manager modules alike:

```nix
imports = [inputs.packages-nix.nixosModules.default]; # or homeModules.default

programs.grok-build.enable = true;
programs.grok-build-desktop.enable = true;
services.magpie.enable = true; # `magpie serve` as a systemd user service
```

Each package has `programs.<name>.enable` and `programs.<name>.package`.
`services.magpie` also takes `extraArgs`, e.g. `["--web=127.0.0.1:3430"]`.

Or take the packages directly, as `inputs.packages-nix.packages.<system>.<name>`
or through `overlays.default`, which builds them against your nixpkgs.

## Installers behind a login

Citrix's tarball can't be downloaded by a script, so `citrix-workspace-vdi`
takes the file name and hash nixpkgs pins and fetches the file from a mirror:

```nix
pkgs.citrix-workspace-vdi.override {mirror = "https://files.example/packages";}
```

When nixpkgs pins a new one, CI opens an issue ("Put linuxx64-….tar.gz on the
NAS"). Without `mirror`, the file must already be in the store (requireFile).
Zoom publishes no version feed for its Linux VDI plugin; bump the version and
hash in `packages/zoom-vdi/package.nix` by hand.

## Layout

```
packages/<name>/package.nix   the derivation
packages/<name>/module.nix    its NixOS / home-manager module
nvfetcher.toml                where each package's versions and sources come from
_sources/                     nvfetcher's output (generated; do not edit)
ci/<name>.nix                 .github/workflows/<name>.yaml, rendered by actions.nix
```

Every directory under `packages/` is picked up. `package.nix` is called with
nixpkgs plus the other packages, `sources` (`_sources/generated.nix`) and
`flake` (for `flake.lib.licenses.unfree`, which evaluates without
`allowUnfree`). `module.nix` gets `mkProgramModule`
(`lib/mk-program-module.nix`), which covers a package with nothing to configure.

## Updates

`nix develop -c nvfetcher` runs [nvfetcher](https://github.com/berberman/nvfetcher)
over `nvfetcher.toml`: it finds new versions, prefetches them and rewrites
`_sources/`, which packages read as `sources.<entry>` (`src`, `version`, and
`cargoLock` for tredis). Binaries have one entry per platform.

CI ([actions.nix](https://github.com/nialov/actions.nix) renders
`.github/workflows` from `ci/`; run `nix run .#render-workflows` after editing):

- **CI**: `nix flake check` on x86_64-linux and aarch64-linux, building every
  package except `citrix-workspace-vdi` and checking the modules, formatting and
  workflows. On main it also opens an issue for each new file the NAS needs.
- **Update**: daily, runs nvfetcher and opens an "Update sources" PR.
- **Update flake.lock**: weekly, opens a PR.

PRs opened with the default `GITHUB_TOKEN` do not start CI. Add a `PR_TOKEN`
secret (contents and pull-requests write) to have the update PRs checked, and
allow Actions to create pull requests in the repository settings.

To add a package: create `packages/<name>/` with `package.nix` and `module.nix`,
add its entries to `nvfetcher.toml`, and run `nix develop -c nvfetcher`.
