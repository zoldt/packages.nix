{
  lib,
  pkgs,
  harlequin,
  harlequin-oracle,
  python3Packages,
}: let
  pythonPath = python3Packages.makePythonPath [harlequin-oracle];
in
  pkgs.symlinkJoin {
    name = "harlequin-work";
    paths = [harlequin];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for program in harlequin hsql; do
        wrapProgram $out/bin/$program --prefix PYTHONPATH : ${lib.escapeShellArg pythonPath}
        mv $out/bin/$program $out/bin/$program-work
      done
    '';
    meta = (harlequin.meta or {}) // {mainProgram = "harlequin-work";};
  }
