{...}: {
  overlayPackages.tabcmd = final: final.callPackage ./_package.nix {};
}
