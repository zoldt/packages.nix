{...}: {
  overlayPackages = {
    harlequin-oracle = final: final.callPackage ./_package.nix {};
    harlequin-work = final: final.callPackage ./_work-package.nix {harlequin-oracle = final.harlequin-oracle;};
  };
}
