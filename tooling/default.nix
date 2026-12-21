{ ... }: {
  imports = [
    ./git-hooks.nix
#    ./nixfmt.nix
    ./nixtest.nix
    ./statix.nix
    ./treefmt.nix
    ./typenix.nix
  ];
}
