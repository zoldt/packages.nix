# Flake check on both architectures, and an issue for each installer the NAS
# needs.
{
  checkout,
  installNix,
  ...
}: {
  name = "CI";
  on = {
    push.branches = ["main"];
    pull_request = {};
    workflow_dispatch = {};
  };
  concurrency = {
    group = "ci-\${{ github.ref }}";
    cancel-in-progress = true;
  };
  jobs.check = {
    name = "flake check (\${{ matrix.system }})";
    strategy = {
      fail-fast = false;
      matrix.include = [
        {
          system = "x86_64-linux";
          runner = "ubuntu-latest";
        }
        {
          system = "aarch64-linux";
          runner = "ubuntu-24.04-arm";
        }
      ];
    };
    runs-on = "\${{ matrix.runner }}";
    steps = [
      checkout
      installNix
      {
        name = "Check flake";
        # Builds every package for this runner's system; evaluates the rest.
        run = "nix flake check -L --keep-going";
      }
    ];
  };

  # Installers behind a login are fetched from the NAS (a package's
  # passthru.mirrorFiles); each new one gets an issue saying to put it there.
  jobs.mirror-files = {
    "if" = "github.event_name == 'push'";
    permissions = {
      contents = "read";
      issues = "write";
    };
    steps = [
      checkout
      installNix
      {
        name = "Open an issue for each file the NAS needs";
        env.GH_TOKEN = "\${{ github.token }}";
        run = ''
          nix eval --json .#packages.x86_64-linux --apply '
            ps: builtins.concatMap (p: p.mirrorFiles or []) (builtins.attrValues ps)
          ' | jq -c '.[]' | while read -r file; do
            name=$(jq -r .name <<< "$file")
            title="Put $name on the NAS"
            existing=$(gh issue list --state all --search "\"$title\" in:title" --json title \
              --jq "map(select(.title == \"$title\")) | length")
            [[ "$existing" == 0 ]] || continue
            jq -r '"Download `\(.name)` from \(.homepage) and put it in `data/packages/` on the NAS, where hosts fetch it (sha256 `\(.hash)`). Close this once it is there."' <<< "$file" \
              | gh issue create --title "$title" --body-file -
          done
        '';
      }
    ];
  };
}
