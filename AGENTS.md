# Agent instructions

Greenfield [Den](https://github.com/denful/den) flake for custom **non-AI**
packages and reusable NixOS / Home Manager aspects and options. Consumed as a
flake input by [zoldt/zen](https://github.com/zoldt/zen); see
[README.md](README.md) for exports, layout, and commands.

## Scope and boundaries

This repo owns custom non-AI packages not in nixpkgs and reusable NixOS / Home
Manager aspects and custom options. Put AI harnesses and AI tools in
`zoldt/agents.nix`, Neovim and reusable dev shells in `zoldt/dev.nix`, host
configs in `zoldt/zen`, and secrets in `zoldt/secrets.nix`. Ignore
`zoldt/packages.nix.old` unless intentionally porting a package into Den. Never
add `zoldt/zen` as a flake input.

## Core principles

- **One way to do each thing.** Follow these rules even when nearby code
  doesn't; update `AGENTS.md` in the same change when a rule changes. Ask
  before introducing a new recurring convention.
- **Research upstream APIs before writing code.** Inspect actual public APIs,
  top-level exports, helpers, and live docs before writing custom code,
  wrappers, or glue — do not stop at the first snippet that appears to work.
  Prefer nixpkgs packages, upstream NixOS / Home Manager options, Den
  batteries (`den.batteries.*`), and built-in library helpers over custom code.
  Do not write shell scripts or wrapper boilerplate when a pure flake output
  (`flake.*` + `nix eval --raw`) or direct runnable package (`packages.<name>`)
  already fits. When nothing upstream fits, briefly state what docs or exports
  you checked and why before writing custom code.
- **Code is the docs.** Put *why* in comments beside the code; keep
  `README.md` as an export/layout/command map and `AGENTS.md` for rules.
- **Names and formatting.** Use kebab-case for files, packages, modules,
  aspects, and options. Format with `nix fmt` (`pkgs.nixfmt-tree`, official RFC
  166 `nixfmt` with `[ whitespace ]` and `{ whitespace }`). `flake-file.formatter`
  uses its built-in default `pkgs: pkgs.nixfmt` — do not override it.
- **Scope and verification.** Treat docs-only requests as docs-only, keep
  rules with the component that owns them, and verify the requested outcome on
  the affected target before calling it fixed (reporting separately what was
  edited, checked, and activated).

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
  - Standard modules (single source of truth): `nixosModules.default`,
    `nixosModules.overlay`, and `homeModules.default`.
  - Thin Den namespace wrappers via `inputs.den.namespace "packages" true`
    (`flake.denful.packages.*`): `overlay`, `schema.conf`, and reusable
    `<feature>` aspects.
  - `devShells.<system>.nix` (aliased to `devShells.<system>.default`).
- **Dual export & Denful module requirements**:
  - `nixosModules.*` and `homeModules.*` are the **single source of truth**
    with typed options (and `.enable` flags) so this flake works identically
    to any standard NixOS / Home Manager flake. Declare
    `options.flake.homeModules = lib.mkOption { type = lib.types.lazyAttrsOf lib.types.deferredModule; default = { }; };`
    in `modules/defaults.nix` (`flake-parts` does not declare
    `flake.homeModules` — do not add a `home-manager` input just for that
    option). Give dual-exported modules explicit `key` strings (e.g.
    `key = "packages.nix#homeModules.default"`) so repeated imports deduplicate
    cleanly.
  - Thin `denful.packages.*` aspects wrap those modules without duplicating
    logic (inclusion activates a Den aspect).
  - Always include a `description` string on any custom `den.classes.<name>`
    or `packages.classes.<name>` declaration (required by Den's
    `classSchemaType`).
  - Use direct nesting for new sub-aspects (`packages.<group>.<child>`),
    reserving `provides` for cross-entity routing (`provides.to-users.homeManager`).
  - Parameterize via typed module options, `packages.schema.*`, or aspect
    custom submodules (never export `__functor`-based factories or non-context
    named-arg factory functions directly as top-level keys in
    `flake.denful.packages`; Den's `namespace.nix` strips `__functor` on import,
    and `coercedProviderType` treats named-arg functions as Den pipeline
    context bindings).
  - Namespace-level `classes` merge automatically into `den.classes` on
    import; namespace-level `schema` (`packages.schema.conf`) is imported
    explicitly into `den.schema.conf` by `zen`.
- **Empty-attrset stubbing**: During initial scaffolding, stub planned modules
  (`nixosModules.{default,overlay}`, `homeModules.default`), aspects (`overlay`,
  `<feature>`), and `schema.conf` as `{ }`, and `overlays.default` as
  `_final: _prev: { }`, so `zen` can wire them immediately without defensive
  shims.
- **Auto-discovery (`import-tree`) & layout**: Every `.nix` file under
  `modules/` is imported automatically; prefix helper files or directories
  imported explicitly with `_` so `import-tree` skips them. Keep flake/Den
  wiring flat in `modules/` and put implementation details (including
  `dev-shells/`, never installed system-wide) in domain directories. Any module
  that only exists to provide a function for other modules must live in a
  `lib/` (auto-imported, exposing `flake.lib.*` / `den.lib.*`) or `_lib/`
  (skipped by `import-tree`, imported explicitly) directory, named
  `<function-name>.nix` in kebab-case matching the function it provides.
- **Dev shell convention**: `modules/dev-shells/nix.nix` exposes
  `devShells.<system>.nix` (aliased to `devShells.<system>.default`) and
  inherits from [zoldt/dev.nix](https://github.com/zoldt/dev.nix)
  (`inputsFrom = [ inputs.dev.devShells.${system}.nix ]` or includes
  `inputs'.dev.packages.default`) so Trent's `nvf` Neovim, `nixd`, `nixfmt`,
  and `nixfmt-tree` are always available in the shell.
- **Flake output placement**: Use `flake.*` (no `perSystem`) for pure
  system-independent outputs; use `perSystem` for repo utilities
  (`devShells.*`, `formatter = pkgs.nixfmt-tree`, standalone runnable
  `packages.<name>`). Expose runnable scripts/CLIs directly as
  `packages.<name>` rather than adding redundant `apps.<name>` wrappers.
- **Den & NixOS gotchas**:
  - Keep `imports = [ ... ];` at the top level of a NixOS / Home Manager
    module, never inside `lib.mkMerge`.
  - Use `packages.schema.conf` / `den.schema.conf` for single-valued scalar
    options; reserve `den.attributes` for multi-producer pools (readers
    always receive a list).
  - Deliver Home Manager config at top-level `homeManager` for aspects included
    on a user or standalone home, and via `provides.to-users.homeManager` for
    aspects included on a host targeting its hosted users.
  - Never write defensive `lib.optional` existence-check shims for sibling
    exports; rely on `{ }` stubs and real contracts.
- **Backend-agnostic secrets**: Never import or couple to `sops-nix` or declare
  `sops.*` options in `packages.nix`. If a reusable module needs credentials,
  standardize on a single mutually-exclusive typed secret-source submodule
  (`{ file; env; command; }`) so consumers wire secrets from `secrets.nix`,
  `agenix`, OpenBao, or plain files.
- **Packaging**: Keep one directory per package under `packages/<name>/`, use
  standard nixpkgs builders, and use proven source-update tooling (such as
  `nvfetcher` or `nix-update`) instead of hand-written update scripts.
- **Standard `nixpkgs` URL & declarative `flake.nix`**: Set
  `flake-file.inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";`
  and use `github:denful/flake-file` (not the legacy `github:vic/flake-file`
  redirect). Bootstrap a fresh repo once with
  `nix flake init -t github:denful/flake-file#dendritic` (or a minimal
  bootstrap `flake.nix` refreshed with `nix run .#write-flake`); thereafter
  edit `flake-file.inputs` and run `nix run .#write-flake` — never hand-edit
  `flake.nix`.

```text
modules/
  dendritic.nix   # flake-file + den + packages namespace bootstrap, nixfmt-tree formatter
  defaults.nix    # shared defaults, packages.schema.conf, and { } stubs
  lib/ / _lib/    # function-only helpers named <function-name>.nix (kebab-case)
  dev-shells/     # repo devShells (nix.nix: inherits zoldt/dev.nix)
  aspects/        # nixosModules.* / homeModules.* implementations + thin Den wrappers
packages/
  <name>/         # one directory per custom non-AI package
```

## Workflow and verification

- Stage new `.nix` files explicitly by name (`git add <file>`, never
  `git add -A`) — flakes only see Git-tracked files.
- Build every affected package, and run `nix fmt` and `nix flake check`
  (including `check-flake-file`) before pushing.
- Call reusable CI workflows from [zoldt/.github](https://github.com/zoldt/.github)
  pinned by commit SHA instead of duplicating workflow YAML.
- Land changes on `main` via pull requests on topic branches.
- Use non-interactive shell flags (`cp -f`, `mv -f`, `rm -f`, `rm -rf`,
  `ssh -o BatchMode=yes`).
