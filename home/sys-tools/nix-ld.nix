/**
  Configures LD_LIBRARY_PATH for home-manager.
*/
{
  config,
  pkgs,
  lib,
  ...
}:
let
  _config = config;
  _nixld = _config.programs.nix-ld;
in
{

  options.programs.nix-ld =
    let
      inherit (lib)
        mkEnableOption
        mkOption
        types
        ;
    in
    mkOption {
      description = ''
        Local configuration for LD_LIBRARY_PATH.
      '';
      type = types.submodule (
        { ... }: {
          options = {

            enable = mkEnableOption "nix-ld";

            libraries = mkOption {
              description = ''
                List of libraries to include in LD_LIBRARY_PATH.
              '';
              type = with types; listOf package;
              default = [ ];
              example = [
                "pkgs.libsecret"
              ];
            };

          };
        }
      );
      default = { };

    };

  config =
    let
      inherit (lib)
        mkIf
        ;
    in
    mkIf _nixld.enable {

      home.sessionVariables = {
        NIX_LD = "${pkgs.stdenv.cc.bintools.dynamicLinker}";
        NIX_LD_LIBRARY_PATH = lib.makeLibraryPath _nixld.libraries;
      };

    };

}
