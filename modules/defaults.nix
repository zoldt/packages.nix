{ lib, ... }:
{
  # Explicit systems because this provider flake defines no `den.hosts` or `den.homes`
  # for Den to infer target platforms from.
  den.systems = lib.mkDefault [
    "x86_64-linux"
    "aarch64-linux"
    "x86_64-darwin"
    "aarch64-darwin"
  ];

  # Stubbed so `zen` can import `packages.schema.conf` into `den.schema.conf` immediately.
  packages.schema.conf = { };
}
