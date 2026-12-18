# packages.nix

Packages that are in neither nixpkgs nor
[llm-agents.nix](https://github.com/numtide/llm-agents.nix), with NixOS and
home-manager modules. The layout follows llm-agents.nix.

| Package                | What                                                                 |
| ---------------------- | -------------------------------------------------------------------- |
| `magpie`               | magpie CLI; `magpie serve` is its gateway daemon                     |
| `magpie-desktop`       | Magpie desktop app                                                   |
| `grok-build`           | Grok Build's unified CLI, formerly the Cursor CLI (`grok`, `agent`)  |
| `grok-build-desktop`   | Grok Build desktop app, formerly Cursor (`grok-build`)               |
| `posit-cli`            | `posit`, the CLI for Posit products (with rsconnect-python)          |
| `deepwiki-cli`         | DeepWiki CLI                                                         |
| `openwiki-cli`         | LangChain OpenWiki CLI                                               |
| `tredis`               | Terminal UI for Redis                                                |
| `tabcmd`               | Tableau's tabcmd; its source is only reachable from the work network |
| `citrix-workspace-vdi` | nixpkgs' Citrix Workspace with Zoom's VDI plugin linked in           |
| `zoom-vdi`             | Zoom's VDI plugin for Linux                                          |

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
pins the version and hash nixpkgs tracks and fetches the file from a mirror:

```nix
pkgs.citrix-workspace-vdi.override {mirror = "https://files.example/packages";}
```

When a new one is pinned, CI opens an issue ("Put linuxx64-….tar.gz on the
NAS"). Without `mirror`, the file must already be in the store (requireFile).
Zoom publishes no version feed for its Linux VDI plugin; bump
`packages/zoom-vdi/hashes.json` by hand.

## Layout

```
packages/<name>/package.nix   the derivation
packages/<name>/module.nix    its NixOS / home-manager module
packages/<name>/hashes.json   its version and hashes; nothing else pins them
nvfetcher.toml                where each package's new versions come from
ci/default.nix                the GitHub workflows, rendered by actions.nix
```

Every directory under `packages/` is picked up. `package.nix` is called with
nixpkgs plus the other packages and `flake` (for `flake.lib.licenses.unfree`,
which evaluates without `allowUnfree`). `module.nix` gets `mkProgramModule`
(`lib/mk-program-module.nix`), which covers a package with nothing to configure.

## Updates

`nix run .#update` runs [nvfetcher](https://github.com/berberman/nvfetcher)
over `nvfetcher.toml` to find new versions and prefetch them, writes the
results into each `hashes.json`, then runs
[nix-update](https://github.com/Mic92/nix-update) for dependency hashes
(`cargoHash`, `npmDepsHash` and `package-lock.json`). `--filter REGEX` limits it
to some nvfetcher entries.

CI ([actions.nix](https://github.com/nialov/actions.nix) renders
`.github/workflows` from `ci/`; run `nix run .#render-workflows` after editing):

- **CI**: `nix flake check` on x86_64-linux and aarch64-linux, building every
  package except `tabcmd` and checking the modules, formatting and workflows.
- **Update**: daily, opens an "Update packages" PR from `nix run .#update`.
- **Update flake.lock**: weekly, opens a PR.

PRs opened with the default `GITHUB_TOKEN` do not start CI. Add a `PR_TOKEN`
secret (contents and pull-requests write) to have the update PRs checked, and
allow Actions to create pull requests in the repository settings.

To add a package: create `packages/<name>/` with `package.nix`, `module.nix` and
`hashes.json`, and an entry in `nvfetcher.toml`.
