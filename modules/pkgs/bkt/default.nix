{bkt, ...}: {
  overlayPackages.bkt = final: bkt.packages.${final.stdenv.hostPlatform.system}.bkt;
}
