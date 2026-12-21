# Daily: nvfetcher (nvfetcher.toml) refreshes _sources/, as a PR.
{
  checkout,
  installNix,
  prToken,
  ...
}: {
  name = "Update";
  on = {
    schedule = [{cron = "0 6 * * *";}];
    workflow_dispatch = {};
  };
  permissions = {
    contents = "write";
    pull-requests = "write";
  };
  jobs.sources.steps = [
    checkout
    installNix
    {
      # nvchecker takes its GitHub token only from a keyfile.
      name = "Run nvfetcher";
      env.GITHUB_TOKEN = "\${{ github.token }}";
      run = ''
        printf '[keys]\ngithub = "%s"\n' "$GITHUB_TOKEN" > "$RUNNER_TEMP/keyfile.toml"
        nix develop -c nvfetcher --keyfile "$RUNNER_TEMP/keyfile.toml" -l "$RUNNER_TEMP/changelog"
      '';
    }
    {
      uses = "peter-evans/create-pull-request@v8";
      "with" = {
        token = prToken;
        branch = "update/sources";
        delete-branch = true;
        title = "Update sources";
        commit-message = "Update sources";
        body-path = "\${{ runner.temp }}/changelog";
        labels = "dependencies";
        add-paths = "_sources/**";
      };
    }
  ];
}
