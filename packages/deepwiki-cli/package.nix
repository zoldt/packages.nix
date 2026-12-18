# The npm tarball ships a prebuilt dist/; package-lock.json is generated from
# it by `nix run .#update` (nix-update --generate-lockfile, with npm's
# --legacy-peer-deps). Lifecycle scripts are stripped so nothing is built;
# devDependencies are pruned at install.
{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
}: let
  data = lib.importJSON ./hashes.json;
in
  buildNpmPackage {
    pname = "deepwiki";
    inherit (data) version npmDepsHash;

    src = fetchurl {
      url = "https://registry.npmjs.org/@seflless/deepwiki/-/deepwiki-${data.version}.tgz";
      inherit (data) hash;
    };

    # jq by store path: npmDeps also runs postPatch, without nativeBuildInputs.
    postPatch = ''
      ${lib.getExe jq} 'del(.scripts)' package.json > package.json.new
      mv package.json.new package.json
      cp ${./package-lock.json} package-lock.json
    '';

    dontNpmBuild = true;
    # As the lockfile was generated (scripts/update.py).
    npmFlags = ["--legacy-peer-deps"];

    meta = {
      description = "DeepWiki CLI: query DeepWiki docs for GitHub repos";
      homepage = "https://deepwiki.sh";
      license = lib.licenses.mit;
      mainProgram = "deepwiki";
    };
  }
