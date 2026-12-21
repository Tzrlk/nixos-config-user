{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
{

  options.programs.antlr = mkOption {
    description = ''
      Powerful parser generator
    '';
    default = { };
    type = types.submodule (
      { _ }: {
        options = {
          enable = mkEnableOption "antlr";
          package = mkPackageOption pkgs "antlr" { };
        };
      }
    );
  };

  config =
    let

      cfg = config.programs.antlr;

    in
    mkIf cfg.enable {

      home.packages = [ cfg.package ];

    };

}
