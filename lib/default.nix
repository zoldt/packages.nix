# nixpkgs' lib, with an `unfree` license that does not need `allowUnfree` to
# evaluate (as in llm-agents.nix). Packages still say they are unfree.
{inputs, ...}:
inputs.nixpkgs.lib.extend (
  _final: prev: {
    licenses =
      prev.licenses
      // {
        unfree = prev.licenses.unfree // {free = true;};
      };
  }
)
