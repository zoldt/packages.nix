"""Update packages/*/hashes.json from upstream.

nvfetcher (nvfetcher.toml) finds new versions and prefetches sources; this
copies its results into each package's hashes.json, then runs nix-update for
the packages whose dependency hashes follow their source. Run from the repo
root: `nix run .#update [-- --filter REGEX] [--changelog FILE]`.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

BUILD_DIR = Path("_sources")
# Packages whose installer is behind a login, by the nixpkgs attribute that
# tracks it: nixpkgs' requireFile pins the release's version and hash, so both
# are copied from there. CI then opens an issue to put the file on the NAS.
FROM_NIXPKGS = {"citrix-workspace-vdi": "citrix-workspace"}
NIX_UPDATE_ARGS = {"cargo": [], "npm": ["--generate-lockfile"]}
# Resolve npm peer dependencies leniently, as upstream's pnpm does (openwiki
# 0.10.0 pins a langsmith older than deepagents' peer range). The npm
# packages build with the same --legacy-peer-deps.
NIX_UPDATE_ENV = {"cargo": {}, "npm": {"npm_config_legacy_peer_deps": "true"}}


def set_path(data: dict, path: str, value: str) -> None:
    *parents, leaf = path.split(".")
    for key in parents:
        data = data.setdefault(key, {})
    data[leaf] = value


def get_path(data: dict, path: str) -> object:
    for key in path.split("."):
        data = data.get(key, {}) if isinstance(data, dict) else {}
    return data or None


def run_nvfetcher(filter_regex: str | None) -> dict:
    cmd = ["nvfetcher", "-c", "nvfetcher.toml", "-o", str(BUILD_DIR)]
    if filter_regex:
        cmd += ["--filter", filter_regex]
    with tempfile.TemporaryDirectory() as tmp:
        # Authenticated GitHub API calls: CI passes GITHUB_TOKEN.
        if token := os.environ.get("GITHUB_TOKEN"):
            keyfile = Path(tmp, "keyfile.toml")
            keyfile.write_text(f'[keys]\ngithub = "{token}"\n')
            cmd += ["--keyfile", str(keyfile)]
        subprocess.run(cmd, check=True)
    return json.loads((BUILD_DIR / "generated.json").read_text())


def entry_fields(name: str, entry: dict) -> dict[str, str]:
    """The hashes.json fields one nvfetcher entry sets, by JSON path."""
    passthru = entry.get("passthru") or {}
    fields = {passthru.get("hash", "hash"): entry["src"]["sha256"]}
    version = entry["version"]
    if regex := passthru.get("version_regex"):
        match = re.fullmatch(regex, version)
        if match is None:
            sys.exit(f"{name}: version {version!r} does not match {regex!r}")
        fields.update(match.groupdict())
    else:
        fields[passthru.get("version", "version")] = version
    return fields


def apply(generated: dict) -> dict[str, tuple[dict, dict]]:
    """Write generated.json into hashes.json; return {package: (old, new)}."""
    updates: dict[str, dict[str, str]] = {}
    for name, entry in sorted(generated.items()):
        package = (entry.get("passthru") or {}).get("package")
        if package is None:
            continue
        fields = updates.setdefault(package, {})
        for path, value in entry_fields(name, entry).items():
            # Version fields shared by several entries (one per platform).
            if fields.get(path, value) != value:
                sys.exit(f"{package}: entries disagree on {path}: {fields[path]} vs {value}")
            fields[path] = value

    changed = {}
    for package, fields in updates.items():
        hashes_file = Path("packages", package, "hashes.json")
        old = json.loads(hashes_file.read_text())
        new = json.loads(hashes_file.read_text())
        for path, value in fields.items():
            set_path(new, path, value)
        if new != old:
            hashes_file.write_text(json.dumps(new, indent=2) + "\n")
            changed[package] = (old, new)
    return changed


def sync_from_nixpkgs(filter_regex: str | None) -> dict[str, tuple[dict, dict]]:
    changed = {}
    for package, attr in FROM_NIXPKGS.items():
        if filter_regex and not re.search(filter_regex, package):
            continue
        pinned = json.loads(
            subprocess.run(
                [
                    "nix",
                    "eval",
                    "--json",
                    "--inputs-from",
                    ".",
                    f"nixpkgs#{attr}",
                    "--apply",
                    'p: {inherit (p) version; hash = builtins.convertHash {hash = p.src.outputHash; hashAlgo = "sha256"; toHashFormat = "sri";};}',
                ],
                check=True,
                capture_output=True,
                text=True,
            ).stdout
        )
        hashes_file = Path("packages", package, "hashes.json")
        old = json.loads(hashes_file.read_text())
        new = old | pinned
        if new != old:
            hashes_file.write_text(json.dumps(new, indent=2) + "\n")
            changed[package] = (old, new)
    return changed


def update_dependencies(generated: dict, packages: set[str]) -> None:
    for entry in generated.values():
        passthru = entry.get("passthru") or {}
        package, deps = passthru.get("package"), passthru.get("deps")
        if package not in packages or deps is None:
            continue
        subprocess.run(
            [
                "nix-update",
                "--flake",
                "--version=skip",
                f"--override-filename=packages/{package}/hashes.json",
                *NIX_UPDATE_ARGS[deps],
                package,
            ],
            check=True,
            env=os.environ | NIX_UPDATE_ENV[deps],
        )


def changelog(changed: dict[str, tuple[dict, dict]]) -> list[str]:
    lines = []
    for package, (old, new) in sorted(changed.items()):
        versions = [
            f"{path}: {get_path(old, path)} → {get_path(new, path)}"
            for path in ("version", "rsconnect-python.version")
            if get_path(old, path) != get_path(new, path)
        ]
        lines.append(f"{package}: {', '.join(versions) or 'hashes'}")
    return lines


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--filter", help="only update nvfetcher entries matching this regex")
    parser.add_argument("--changelog", type=Path, help="write one line per updated package here")
    parser.add_argument(
        "--deps",
        action="append",
        default=[],
        metavar="PACKAGE",
        help="also refresh this package's dependency hashes when its source did not change",
    )
    args = parser.parse_args()

    generated = run_nvfetcher(args.filter)
    changed = apply(generated) | sync_from_nixpkgs(args.filter)
    update_dependencies(generated, set(changed) | set(args.deps))

    lines = changelog(changed)
    print("\n".join(lines) if lines else "Everything is up to date.")
    if args.changelog:
        args.changelog.write_text("".join(f"{line}\n" for line in lines))


if __name__ == "__main__":
    main()
