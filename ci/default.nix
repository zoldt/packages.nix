# GitHub workflows, written to .github/workflows by `nix run .#render-workflows`
# (actions.nix). The `workflows` check fails when the two differ.
{lib, ...}: let
  checkout = {uses = "actions/checkout@v7";};
  installNix = {
    uses = "cachix/install-nix-action@v32";
    "with".github_access_token = "\${{ secrets.GITHUB_TOKEN }}";
  };
  # PRs opened with the default token do not start other workflows, so the
  # update PRs would go unchecked. A PR_TOKEN secret (a fine-grained token or
  # app token with contents and pull-requests write) avoids that.
  prToken = "\${{ secrets.PR_TOKEN || github.token }}";
in {
  defaultValues.jobs = {
    runs-on = "ubuntu-latest";
    timeout-minutes = 120;
  };

  workflows.".github/workflows/ci.yaml" = {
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
  };

  workflows.".github/workflows/update.yaml" = {
    name = "Update";
    on = {
      schedule = [{cron = "0 6 * * *";}];
      workflow_dispatch.inputs.filter = {
        description = "Only update nvfetcher entries matching this regex (empty: all)";
        required = false;
        default = "";
      };
    };
    permissions = {
      contents = "write";
      pull-requests = "write";
    };
    jobs.packages = {
      steps = [
        checkout
        installNix
        {
          # nvfetcher only prefetches what changed since the cached run.
          name = "Restore nvfetcher state";
          uses = "actions/cache@v6";
          "with" = {
            path = "_sources";
            key = "nvfetcher-\${{ hashFiles('nvfetcher.toml') }}-\${{ github.run_id }}";
            restore-keys = "nvfetcher-\${{ hashFiles('nvfetcher.toml') }}-";
          };
        }
        {
          name = "Update packages";
          env = {
            GITHUB_TOKEN = "\${{ secrets.GITHUB_TOKEN }}";
            FILTER = "\${{ inputs.filter }}";
          };
          run = ''
            nix run .#update -- ''${FILTER:+--filter "$FILTER"} --changelog "$RUNNER_TEMP/changelog"
            {
              echo 'Updated by `nix run .#update` (nvfetcher, nix-update):'
              echo
              sed 's/^/- /' "$RUNNER_TEMP/changelog"
            } > "$RUNNER_TEMP/body.md"
          '';
        }
        {
          name = "Open pull request";
          uses = "peter-evans/create-pull-request@v8";
          "with" = {
            token = prToken;
            branch = "update/packages";
            delete-branch = true;
            title = "Update packages";
            commit-message = "Update packages";
            body-path = "\${{ runner.temp }}/body.md";
            labels = "dependencies";
            add-paths = lib.concatLines ["packages/**"];
          };
        }
      ];
    };
  };

  workflows.".github/workflows/update-flake-lock.yaml" = {
    name = "Update flake.lock";
    on = {
      schedule = [{cron = "0 6 * * 1";}];
      workflow_dispatch = {};
    };
    permissions = {
      contents = "write";
      pull-requests = "write";
    };
    jobs.flake-lock.steps = [
      checkout
      installNix
      {
        name = "Update flake.lock";
        uses = "DeterminateSystems/update-flake-lock@v29";
        "with" = {
          token = prToken;
          branch = "update/flake-lock";
          pr-title = "Update flake.lock";
          pr-labels = "dependencies";
        };
      }
    ];
  };
}
