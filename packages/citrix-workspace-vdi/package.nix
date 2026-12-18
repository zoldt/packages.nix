# nixpkgs' Citrix Workspace client with Zoom's VDI plugin (../zoom-vdi) linked
# in, so Zoom's audio and video run on this machine instead of through the
# remote desktop.
#
# Citrix's tarball is behind a login. hashes.json pins its version and hash,
# copied from nixpkgs by `nix run .#update`; a new one gets an issue to put the
# file on the NAS. `mirror` is a URL holding the file under its own name
# (passthru.mirrorFiles): with it, the tarball is fetched from there; without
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
  data = lib.importJSON ./hashes.json;
  name = "linuxx64-${data.version}.tar.gz";
  homepage = "https://www.citrix.com/downloads/workspace-app/linux/workspace-app-for-linux-latest.html";
in
  citrix-workspace.overrideAttrs (old: {
    pname = "citrix-workspace-vdi";
    inherit (data) version;

    src =
      if mirror == null
      then
        requireFile {
          inherit name;
          inherit (data) hash;
          message = "Download ${name} from ${homepage}, then nix-store --add-fixed sha256 ${name}.";
          meta.license = flake.lib.licenses.unfree;
        }
      else
        fetchurl {
          url = "${mirror}/${name}";
          inherit (data) hash;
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

    # The files `mirror` must hold. CI opens an issue for each new one.
    passthru =
      (old.passthru or {})
      // {
        mirrorFiles = [
          {
            inherit name homepage;
            inherit (data) hash;
          }
        ];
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
