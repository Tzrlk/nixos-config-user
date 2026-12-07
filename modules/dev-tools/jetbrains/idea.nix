{ config, pkgs, lib, inputs, ... }: let
  _config = config;
  _idea   = _config.programs.idea;
in {

  options = let
    inherit (lib)
      mkPackageOption
      mkEnableOption
      mkOption
      types;
  in {
    programs.idea = mkOption {
      description = ''
        Local configuration for installation of IntelliJ IDEA.
      '';
      type = types.submodule ({ ... }: {
        options = {

          enable = mkEnableOption "idea";

          package = mkPackageOption pkgs [ "jetbrains" "idea" ] {};

          vmoptions = mkOption {
            description = ''
              Values to populate $IDEA_HOME/idea64.vmoptions with.
            '';
            type = with types; nullOr (listOf str);
            default = null;
            example = [
              "-Dide.managed.by.toolbox=false"
              "-Xmx1735m"
            ];
          };

          plugins = mkOption {
            description = ''
              IDs of the plugins to install with the IDE.
            '';
            type = with types; listOf str;
            default = [];
            example = [
              "Docker"
              "name.kropp.intellij.makefile"
              "nix-idea"
              "org.editorconfig.editorconfigjetbrains"
              "org.jetbrains.plugins.terminal"
              "org.jetbrains.plugins.yaml"
            ];
          };

        };
      });
      default = {};
    };
  };

  config = let
    inherit (lib)
      concatStringsSep
      attrValues
      mkIf;
    inherit (inputs.nix-jetbrains-plugins.lib)
      pluginsForIde;
    inherit (pkgs.jetbrains.plugins)
      addPlugins;

    # First resolve the plugin list for the currently selected IDE package.
    plugins = pluginsForIde pkgs _idea.package _idea.plugins;

    # Next reconstruct the IDE package to include all desired plugins.
    ideaPkg = addPlugins _idea.package (attrValues plugins);

    # Finally, patch the package to update vm options if appropriate.
    ideaCfg = ideaPkg.overrideAttrs (attrsFinal: attrsPrev: attrsPrev // {

      vmopts = if _idea.vmoptions != null
        then concatStringsSep "\n" _idea.vmoptions
        else null; # why not attrsPrev.vmopts?

      # TODO: extraLdPath
      # TODO: extraWrapperArgs

    });

    # Build a desktop item that works with WSLg. Gets created in
    # ~/.nix-profile/share/applications/ and needs symlinking to
    # /usr/share/applications to be picked-up.
    ideaApp = pkgs.makeDesktopItem {

      name        = _idea.package.name;
      desktopName = "${_idea.package.product} ${_idea.package.version}";
      genericName = _idea.package.meta.description;
      comment     = lib.strings.replaceString "\n" " "
        _idea.package.meta.longDescription;
      categories  = [ "Development" "IDE" ];

      icon = "${ideaCfg}/intellij-idea/bin/idea.png";
      exec = "${ideaCfg}/bin/intellij-idea";

      startupWMClass = "jetbrains-idea";
      startupNotify  = true;
      terminal       = false;

    };

  in mkIf _idea.enable {

    # Add our package to the install list.
    home.packages = [ ideaCfg ideaApp ];

    # Add our package to the remote list.
    programs.jetbrains-remote.ides = [ ideaCfg ];

  };

}
