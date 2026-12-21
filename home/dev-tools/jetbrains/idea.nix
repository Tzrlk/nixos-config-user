{
  config,
  pkgs,
  lib,
  inputs,
  system,
  ...
}:
let
  inherit (inputs)
    nix-jetbrains-plugins
    ;
  _config = config;
  _idea = _config.programs.idea;
in
{

  options =
    let
      inherit (lib)
        mkPackageOption
        mkEnableOption
        mkOption
        types
        ;
    in
    {
      programs.idea = mkOption {
        description = ''
          Local configuration for installation of IntelliJ IDEA.
        '';
        type = types.submodule (
          { ... }: {
            options = {

              enable = mkEnableOption "idea";

              package = mkPackageOption pkgs "intellij-idea" { };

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
                default = [ ];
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
          }
        );
        default = { };
      };
    };

  config =
    let
      inherit (builtins)
        filter
        ;
      inherit (lib)
        concatStringsSep
        attrValues
        warn
        mkIf
        ;
      inherit (nix-jetbrains-plugins.lib)
        pluginsForIdeWith
        ;
      inherit (pkgs.jetbrains.plugins)
        addPlugins
        ;

      # Completely resolve the appropriate IDE package, and configure it with
      # whatever config overrides are needed.
      # @ts: Derivation
      ideaPkg = _idea.package.overrideAttrs (
        final: prev:
        prev
        // {

          vmopts = if _idea.vmoptions != null then concatStringsSep "\n" _idea.vmoptions else prev.vmopts;

          extraLdPath =
            prev.extraLdPath
            ++ (with pkgs; [
              libsecret # For native keychain support.
            ]);

          extraWrapperArgs = prev.extraWrapperArgs ++ [
            # Nothing yet.
          ];

        }
      );

      # First resolve the set of all plugins for this version of idea.
      # @ts: { [key: string]: Derivation }
      pluginsAll = with ideaPkg; nix-jetbrains-plugins.plugins.${system}.${pname}.${version};

      # Function that checks items against the available plugins and emits a
      # warning if missing. Can be used to filter a plugin list.
      # @ts: (pluginId: string) => boolean
      pluginsFilter =
        pluginId:
        if !(pluginsAll ? ${pluginId}) then
          (with ideaPkg; warn "Plugin ${pluginId} not available for ${system} ${pname} ${version}." false)
        else
          true;

      # Apply our filter to the configured plugin options to get our filtered ids
      # that can safely be used with `pluginsForIdeWith`.
      # @ts: string[]
      pluginsList = filter pluginsFilter _idea.plugins;

      # Whatever special plugin overrides are needed.
      pluginCfg = {
        extraOverrides = {
        };
      };

      # Resolve the plugins for this IDE package.
      # @ts: { [key: string]: Derivation }
      ideaPlugins = pluginsForIdeWith pluginCfg pkgs ideaPkg pluginsList;

      # Reconstruct the IDE package to include all desired plugins.
      ideaCfg = addPlugins _idea.package (attrValues ideaPlugins);

      # Build a desktop item that works with WSLg. Gets created in
      # ~/.nix-profile/share/applications/ and needs symlinking to
      # /usr/share/applications to be picked-up.
      # @ts: Derivation
      ideaApp = pkgs.makeDesktopItem {

        name = _idea.package.name;
        desktopName = "${_idea.package.product} ${_idea.package.version}";
        genericName = _idea.package.meta.description;
        comment = lib.strings.replaceString "\n" " " _idea.package.meta.longDescription;
        categories = [
          "Development"
          "IDE"
        ];

        icon = "${ideaCfg}/intellij-idea/bin/idea.png";
        exec = "${ideaCfg}/bin/intellij-idea";

        startupWMClass = "jetbrains-idea";
        startupNotify = true;
        terminal = false;

      };

    in
    mkIf _idea.enable {

      # Add our package to the install list.
      home.packages = [
        ideaCfg
        ideaApp
      ];

      # Add our package to the remote list.
      programs.jetbrains-remote.ides = [ ideaCfg ];

    };

}
