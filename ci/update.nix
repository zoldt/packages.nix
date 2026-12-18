# Daily: nvfetcher and nix-update, as a PR.
{
  lib,
  checkout,
  installNix,
  prToken,
  ...
}: {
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
}
