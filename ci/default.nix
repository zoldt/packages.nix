# GitHub workflows, written to .github/workflows by `nix run .#render-workflows`
# (actions.nix). The `workflows` check fails when the two differ.
#
# Each other file here is one workflow: <name>.nix renders to
# .github/workflows/<name>.yaml. It is a function of `lib`, the values in
# `shared` below and `mirrored` (from flake.nix), returning the workflow.
{
  lib,
  mirrored,
  ...
}: let
  shared = {
    inherit lib mirrored;
    checkout = {uses = "actions/checkout@v7";};
    installNix = {
      uses = "cachix/install-nix-action@v32";
      "with".github_access_token = "\${{ secrets.GITHUB_TOKEN }}";
    };
    # PRs opened with the default token do not start other workflows, so the
    # update PRs would go unchecked. A PR_TOKEN secret (a fine-grained token or
    # app token with contents and pull-requests write) avoids that.
    prToken = "\${{ secrets.PR_TOKEN || github.token }}";
  };

  files = lib.attrNames (lib.filterAttrs
    (name: type: type == "regular" && lib.hasSuffix ".nix" name && name != "default.nix")
    (builtins.readDir ./.));
in {
  defaultValues.jobs = {
    runs-on = "ubuntu-latest";
    timeout-minutes = 120;
  };

  workflows = lib.listToAttrs (map (file: {
      name = ".github/workflows/${lib.removeSuffix ".nix" file}.yaml";
      value = import ./${file} shared;
    })
    files);
}
