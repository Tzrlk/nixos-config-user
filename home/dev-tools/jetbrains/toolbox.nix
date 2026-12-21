{
  config,
  pkgs,
  lib,
  ...
}:
let
  _config = config;
  _toolbox = _config.programs.jetbrains-toolbox;
in
{

  options.programs.jetbrains-toolbox =
    let
      inherit (lib)
        mkEnableOption
        mkOption
        types
        ;
    in
    mkOption {
      description = ''
        Local configuration for installation of JetBrains Toolbox.
      '';
      type = types.submodule (
        { _ }: {
          options = {

            enable = mkEnableOption "jetbrains-toolbox";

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
      inherit (lib.hm.dag)
        entryAfter
        ;

      boxDir = "\${XDG_DATA_HOME}/JetBrains/Toolbox";
      boxStore = "${boxDir}/.storage.json";

    in
    mkIf _toolbox.enable {

      xdg.mimeApps.defaultApplications = {
        "x-scheme-handler/jetbrains" = [ "jetbrains-toolbox.desktop" ];
      };

      home = {

        packages = [ pkgs.jetbrains-toolbox ];
        sessionPath = [ "${boxDir}/scripts" ];

        # Post-apply script to set "preferredKeychain": "linux-fallback" in
        # ~/.local/share/JetBrains/Toolbox/.storage.json
        # NOTE: `run` is used here to respect home-manager dry-run.
        activation.toolbox-patch =
          entryAfter [ "writeBoundary" ] # language=bash
            ''

              # Ensure the toolbox dir actually exists.
              if [ ! -d "${boxDir}" ]; then
                run mkdir -p "${boxDir}"
              fi

              # Default content in case the file is missing.
              content='{}'

              # If the file does exist, however, we'll read it in and update it.
              if [ -f "${boxStore}" ]; then
                content="$(<"${boxStore}")"
              fi

              # Patch the content with the needed properties.
              content="$$(
                ${pkgs.jq}/bin/jq \
                  '.preferredKeychain="linux-fallback"' \
                  <<<"$${content}"
              )"

              # Finally, save the created/updated content
              run ${pkgs.bash}/bin/bash -c "
                echo \"$${content}\" >\"${boxStore}\"
              "

            '';

      };

      # Install any required libraries for nix-ld to support downloaded IDEs.
      # See https://nixos.wiki/wiki/Jetbrains_Tools for more context.
      # FIXME: Looks like a nixos-only program option at the moment.
      #    programs.nix-ld = {
      #      enable = true;
      #      libraries = with pkgs; [
      #        # fill-in as needed.
      #      ];
      #    };

    };
}
