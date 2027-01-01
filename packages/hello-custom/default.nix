{
  lib,
  writeShellApplication,
}:
writeShellApplication {
  name = "hello-custom";
  text = ''
    printf 'hello from packages.nix\n'
  '';
  meta = {
    description = "Sample custom non-AI package for packages.nix";
    mainProgram = "hello-custom";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
