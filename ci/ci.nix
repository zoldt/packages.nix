# Flake check on both architectures, and an issue for each installer the NAS
# needs.
{
  checkout,
  installNix,
  mirrored,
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
  # passthru.mirrorFile); each new one gets an issue saying to put it there.
  # create-an-issue skips a title it has used before, open or closed.
  jobs.mirror-file = {
    "if" = "github.event_name == 'push'";
    strategy.matrix.package = mirrored;
    permissions = {
      contents = "read";
      issues = "write";
    };
    steps = [
      checkout
      installNix
      {
        name = "Read the file's name, hash and homepage";
        run = ''
          nix eval --json .#packages.x86_64-linux.''${{ matrix.package }}.mirrorFile \
            | jq -r 'to_entries[] | "FILE_\(.key | ascii_upcase)=\(.value)"' >> "$GITHUB_ENV"
        '';
      }
      {
        uses = "JasonEtco/create-an-issue@v2";
        env.GITHUB_TOKEN = "\${{ github.token }}";
        "with" = {
          filename = ".github/mirror-file.md";
          search_existing = "all";
          update_existing = false;
        };
      }
    ];
  };
}
