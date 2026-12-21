# Statix tool config
# https://github.com/oppiliappan/statix
# https://github.com/molybdenumsoftware/statix
{ ... }: {
  imports = [
    ./git-hooks.nix
  ];
  perSystem = { pkgs, ... }: {

    # Enable statix checking as pre-commit hook.
    pre-commit.settings.hooks.statix = {
      enable = true;
      package = pkgs.statix;
    };

  };
}
