# `posit`, the CLI for Posit products. Its Connect commands wrap
# rsconnect-python, which nixpkgs does not have, so it is built here too.
{
  lib,
  python3Packages,
}: let
  data = lib.importJSON ./hashes.json;

  rsconnect-python = python3Packages.buildPythonPackage rec {
    pname = "rsconnect-python";
    inherit (data.rsconnect-python) version;
    pyproject = true;

    src = python3Packages.fetchPypi {
      pname = "rsconnect_python";
      inherit version;
      inherit (data.rsconnect-python) hash;
    };

    # Pins uv_build to a minor release nixpkgs may not have.
    postPatch = ''
      sed -i 's/"uv_build[^"]*"/"uv_build"/' pyproject.toml
    '';

    build-system = [python3Packages.uv-build];
    dependencies = with python3Packages; [
      click
      packaging
      pip
      pyjwt
      semver
      uv
    ];
    optional-dependencies.keyring = [python3Packages.keyring];

    pythonImportsCheck = ["rsconnect"];

    meta = {
      description = "Command-line interface for Posit Connect";
      homepage = "https://github.com/posit-dev/rsconnect-python";
      license = lib.licenses.mit;
      mainProgram = "rsconnect";
    };
  };
in
  python3Packages.buildPythonApplication {
    pname = "posit-cli";
    inherit (data) version;
    pyproject = true;

    src = python3Packages.fetchPypi {
      pname = "posit_cli";
      inherit (data) version hash;
    };

    build-system = with python3Packages; [hatchling hatch-vcs];
    dependencies = with python3Packages; [
      click
      jq
      keyring
      rsconnect-python
    ];

    pythonImportsCheck = ["posit_cli"];

    passthru = {inherit rsconnect-python;};

    meta = {
      description = "CLI for Posit products";
      homepage = "https://github.com/posit-dev/posit-cli";
      license = lib.licenses.mit;
      mainProgram = "posit";
    };
  }
