# nixpkgs' Citrix Workspace client with Zoom's VDI plugin (../zoom-vdi) linked
# in, so Zoom's audio and video run on this machine instead of through the
# remote desktop.
#
# Citrix's tarball is behind a login, so nixpkgs pins it with requireFile; this
# takes the same file (name and hash) from there, and CI opens an issue to put
# each new one on the NAS (passthru.mirrorFile). `mirror` is a URL holding the
# file under its own name: with it, the tarball is fetched from there; without
# it, it must already be in the store (requireFile). Either way the store path
# is the same.
{
  lib,
  flake,
  citrix-workspace,
  zoom-vdi,
  fetchurl,
  requireFile,
  python3,
  mirror ? null,
}: let
  inherit (citrix-workspace.src) name;
  hash = builtins.convertHash {
    hash = citrix-workspace.src.outputHash;
    hashAlgo = "sha256";
    toHashFormat = "sri";
  };
  homepage = "https://www.citrix.com/downloads/workspace-app/linux/workspace-app-for-linux-latest.html";
in
  citrix-workspace.overrideAttrs (old: {
    pname = "citrix-workspace-vdi";

    src =
      if mirror == null
      then
        requireFile {
          inherit name hash;
          message = "Download ${name} from ${homepage}, then nix-store --add-fixed sha256 ${name}.";
          meta.license = flake.lib.licenses.unfree;
        }
      else
        fetchurl {
          url = "${mirror}/${name}";
          inherit hash;
        };

    nativeBuildInputs = (old.nativeBuildInputs or []) ++ [python3];
    postInstall =
      (old.postInstall or "")
      + ''
        root="$out/opt/citrix-icaclient"
        ln -s ${zoom-vdi}/lib/libZoomPlugin.so "$root/ZoomMedia.so"
        chmod u+w "$root/config/module.ini"
        python3 ${./configure.py} "$root/config/module.ini"
      '';

    # The file `mirror` must hold. CI opens an issue for each new one.
    passthru =
      (old.passthru or {})
      // {
        mirrorFile = {inherit name hash homepage;};
      };

    meta =
      old.meta
      // {
        description = "Citrix Workspace with Zoom's VDI plugin";
        inherit homepage;
        license = flake.lib.licenses.unfree;
        platforms = ["x86_64-linux"];
      };
  })
