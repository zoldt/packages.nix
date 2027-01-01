# Agent instructions

Greenfield [Den](https://github.com/denful/den) flake for custom **non-AI**
packages and reusable NixOS / Home Manager aspects and options. Consumed as a
flake input by [zoldt/zen](https://github.com/zoldt/zen); see
[README.md](README.md) for exports, layout, and commands.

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
  `README.md` as an export/layout/command map and `AGENTS.md` for rules.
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

## Exported contract and Denful requirements

- **Published exports** (enumerated in [README.md](README.md)):
  - `packages.<system>.<name>` and `overlays.default` (consumers using
    `home-manager.useGlobalPkgs = true` apply the overlay on `nixos` only).
  - Den namespace `inputs.den.namespace "packages" true`
    (`flake.denful.packages.*`): `overlay`, `schema.conf`, and reusable
    `<feature>` aspects.
- **Denful module requirements**:
  - Expose reusable modules as Den aspects — inclusion activates them (no
    `.enable` flags and no parallel `nixosModules` / `homeModules` boilerplate
    unless an external non-Den consumer requires it).
  - Parameterize via `packages.schema.*` or aspect custom submodules (never
    export `__functor`-based factories or non-context named-arg factory
    functions directly as top-level keys in `flake.denful.packages`; Den's
    `namespace.nix` strips `__functor` on import, and `coercedProviderType`
    treats named-arg functions as Den pipeline context bindings).
  - Namespace-level `classes` merge automatically into `den.classes` on
    import; namespace-level `schema` (`packages.schema.conf`) is imported
    explicitly into `den.schema.conf` by `zen`.
- **Empty-attrset stubbing**: During initial scaffolding, stub planned aspects
  and schema modules (`overlay`, `schema.conf`, `<feature>`) as `{ }` and
  `overlays.default` as `_final: _prev: { }` so `zen` can wire them
  immediately without defensive shims.
- **Packaging**: Keep one directory per package under `packages/<name>/`, use
  standard nixpkgs builders, and use proven source-update tooling (such as
  `nvfetcher` or `nix-update`) instead of hand-written update scripts.
- **Declarative `flake.nix`**: Edit `flake-file.inputs` and run
  `nix run .#write-flake`; never hand-edit `flake.nix`.

```text
modules/
  dendritic.nix   # flake-file + den + packages namespace bootstrap, alejandra formatter
  defaults.nix    # shared defaults, packages.schema.conf, and { } stubs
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
