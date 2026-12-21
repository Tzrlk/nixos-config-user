# This just enables and configures nixfmt within treefmt-nix and pre-commit.
# NOTE: nixfmt-rfc-style is now just an alias for nixfmt.
{ ... }: {
  imports = [
    ./git-hooks.nix
    ./treefmt.nix
  ];
  perSystem = { pkgs, ... }: {

    treefmt.programs.nixfmt = {
      enable = true;
      package = pkgs.nixfmt;
    };

    pre-commit.settings.hooks.nixpkgs-fmt = {
      enable = true;
      package = pkgs.nixfmt;
    };

  };
}
