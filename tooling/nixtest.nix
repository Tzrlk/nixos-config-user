# Sets up more advanced unit testing with autodiscovery.
# https://nixtest.projects.tf/usage/
{ inputs, ... }: {
  imports = [ inputs.nixtest.flakeModule ];
  perSystem =
    { pkgs, ... }:
    let
      ntlib = inputs.nixtest.lib { inherit pkgs; };
    in
    {
      checks.nixtest = ntlib.mkNixtest {
        modules = ntlib.autodiscover { dir = ../.; };
        args = {
          inherit
            ntlib
            pkgs
            ;
        };
      };
    };
}
