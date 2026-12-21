# Sets-up treefmt-nix and its core config.
{ inputs, ... }: {
  imports = [ inputs.treefmt-nix.flakeModule ];
  perSystem = { _, ... }: {
    treefmt = {
      projectRootFile = "flake.nix";
    };
  };
}
