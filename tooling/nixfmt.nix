# This just enables and configures nixfmt within treefmt-nix.
# NOTE: nixfmt-rfc-style is now just an alias for nixfmt.
{ ... }: {
  imports = [
    ./treefmt.nix
  ];
  perSystem = { pkgs, ... }: {

    treefmt.programs.nixfmt = {
      enable = true;
      package = pkgs.nixfmt;
    };

  };
}
