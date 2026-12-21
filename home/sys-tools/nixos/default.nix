{
  inputs,
  system,
  pkgs,
  ...
}:
{

  imports = [
    ./settings.nix
  ];

  config = {

    home.packages = with pkgs; [

      # Make sure we have the currently included version of system
      # manager available.
      inputs.system-manager.packages.${system}.default

      # Make sure we have nh installed as well.
      nh

    ];

  };

}
