# The npm tarball ships a prebuilt dist/; package-lock.json is generated from
# it by `nix run .#update` (nix-update --generate-lockfile, with npm's
# --legacy-peer-deps). Lifecycle scripts are stripped so nothing is built
# beyond native addons (better-sqlite3, compiled by `npm rebuild`);
# devDependencies are pruned at install.
{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  python3,
}: let
  data = lib.importJSON ./hashes.json;
in
  buildNpmPackage {
    pname = "openwiki";
    inherit (data) version npmDepsHash;

    src = fetchurl {
      url = "https://registry.npmjs.org/openwiki/-/openwiki-${data.version}.tgz";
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
    nativeBuildInputs = [python3]; # node-gyp for better-sqlite3

    meta = {
      description = "LangChain OpenWiki CLI";
      homepage = "https://github.com/langchain-ai/openwiki";
      license = lib.licenses.mit;
      mainProgram = "openwiki";
    };
  }
