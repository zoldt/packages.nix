# Agent instructions

Greenfield [Den](https://github.com/denful/den) flake for custom **non-AI**
packages and reusable NixOS / Home Manager modules and options. Consumed as a
flake input by [zoldt/zen](https://github.com/zoldt/zen); see
[README.md](README.md) for layout and commands.

## Scope and boundaries

This repo owns custom non-AI packages not in nixpkgs and reusable NixOS / Home
Manager aspects and custom options. Put AI harnesses and AI tools in
`zoldt/agents.nix`, Neovim in `zoldt/nvim.nix`, host configs in `zoldt/zen`,
and secrets in `zoldt/secrets.nix`. Ignore `zoldt/packages.nix.old` unless
intentionally porting a package into Den. Never add `zoldt/zen` as a flake
input.

## Core principles

- **One way to do each thing.** Follow these rules even when nearby code
  doesn't; update `AGENTS.md` in the same change when a rule changes.
- **Research upstream APIs before writing code.** Check nixpkgs and upstream
  NixOS / Home Manager options before packaging or writing a module here; say
  what you checked if nothing fits.
- **Code is the docs.** Put *why* in comments beside the code; keep
  `README.md` as a layout/command map and `AGENTS.md` for rules.
- **Names and formatting.** Use kebab-case for files, packages, modules,
  aspects, and options. Format with `nix fmt` (`alejandra`).

## Look up current docs first

Check live docs via `.mcp.json` or upstream before guessing Den or Nix APIs:

- **Context7 MCP** (`https://mcp.context7.com/mcp`):
  - `/denful/den` — Den aspects, namespaces, options
  - `/denful/import-tree` — module tree auto-discovery
  - `/denful/flake-file` — declarative `flake.nix` generation
  - `/nixos/nix` — Nix language and flake CLI
- **DeepWiki MCP** (`https://mcp.deepwiki.com/mcp`):
  - `denful/den`
- **Official docs**: https://den.denful.dev

## Exported contract and conventions

- **Exports**:
  - `packages.<system>.<name>` and `overlays.default` (consumers using
    `home-manager.useGlobalPkgs = true` apply the overlay on `nixos` only).
  - Den namespace `inputs.den.namespace "packages" true`
    (`flake.denful.packages.*`) for reusable NixOS / Home Manager aspects and
    custom options.
- **Packaging**: Keep one directory per package under `packages/<name>/`, use
  standard nixpkgs builders, and use proven source-update tooling (such as
  `nvfetcher` or `nix-update`) instead of hand-written update scripts.
- **Declarative `flake.nix`**: Edit `flake-file.inputs` and run
  `nix run .#write-flake`; never hand-edit `flake.nix`.

```text
modules/
  dendritic.nix   # flake-file + den + packages namespace bootstrap, alejandra formatter
  defaults.nix    # shared defaults and options
  dev-shells/     # repo devShells
  aspects/        # reusable NixOS / Home Manager aspects and custom options
packages/
  <name>/         # one directory per custom non-AI package
```

## Workflow and verification

- Stage new `.nix` files explicitly by name (`git add <file>`, never
  `git add -A`) — flakes only see Git-tracked files.
- Build every affected package, and run `nix fmt` and `nix flake check` before
  pushing.
- Call reusable CI workflows from [zoldt/.github](https://github.com/zoldt/.github)
  pinned by commit SHA instead of duplicating workflow YAML.
- Land changes on `main` via pull requests on topic branches.
- Use non-interactive shell flags (`cp -f`, `mv -f`, `rm -f`, `rm -rf`,
  `ssh -o BatchMode=yes`).
