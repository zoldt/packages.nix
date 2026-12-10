{
  lib,
  pkgs,
  python3Packages,
  fetchurl,
}:
python3Packages.buildPythonPackage {
  pname = "harlequin-oracle";
  version = "0.3.0";
  format = "wheel";

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/5d/4e/ea7956324dc7b42fef5c4615f893981f4be5911fdd9bd70835981c490091/harlequin_oracle-0.3.0-py3-none-any.whl";
    hash = "sha256-JFUU09472p7Bt+dy9Jqc+jQfmlaGwIP+fOlLSIzGAz4=";
  };

  pythonRemoveDeps = ["harlequin"];
  propagatedBuildInputs = [python3Packages.oracledb];
  doCheck = false;

  postInstall = ''
    site=$out/${python3Packages.python.sitePackages}
    install -Dm644 ${./_adapter.py} "$site/harlequin_oracle_readonly.py"
    mv "$site/harlequin_oracle.py" "$site/harlequin_oracle_upstream.py"
    printf 'from harlequin_oracle_readonly import *\n' > "$site/harlequin_oracle.py"
  '';

  meta = {
    description = "Oracle database adapter for Harlequin";
    homepage = "https://github.com/gts360/harlequin-oracle";
    license = lib.licenses.mit;
  };
}
