# Weekly: flake.lock, as a PR.
{
  checkout,
  installNix,
  prToken,
  ...
}: {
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
}
