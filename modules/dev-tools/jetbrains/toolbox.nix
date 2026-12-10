{ config, pkgs, lib, ... }: let
  _config  = config;
  _toolbox = _config.programs.jetbrains-toolbox;
in {

  options.programs.jetbrains-toolbox = let
    inherit (lib)
      mkEnableOption
      mkOption
      types;
  in mkOption {
    description = ''
      Local configuration for installation of JetBrains Toolbox.
    '';
    type = types.submodule ({ ... }: {
      options = {

        enable = mkEnableOption "jetbrains-toolbox";

      };
    });
    default = {};
  };

  config = let
    inherit (lib)
      mkIf;
    inherit (lib.hm.dag)
      entryAfter;

    boxDir   = "\${XDG_DATA_HOME}/JetBrains/Toolbox";
    boxStore = "${boxDir}/.storage.json";


  in mkIf _toolbox.enable {

    home.packages = [ pkgs.jetbrains-toolbox ];
    home.sessionPath = [ "${boxDir}/scripts" ];

    xdg.mimeApps.defaultApplications = {
      "x-scheme-handler/jetbrains" = [ "jetbrains-toolbox.desktop" ];
    };

    # Post-apply script to set "preferredKeychain": "linux-fallback" in
    # ~/.local/share/JetBrains/Toolbox/.storage.json
    # NOTE: `run` is used here to play nice with home-manager.
    home.activation.toolbox-patch = entryAfter ["writeBoundary"] ''

      # Ensure the toolbox dir actually exists.
      run mkdir -p "${boxDir}"

      # Ensure the storage file exists.
      run ${pkgs.bash}/bin/bash -c '
        if [ ! -f "${boxStore}" ]; then
          echo "{}" >"${boxStore}"
        fi
      '

      # Update the storage file.
      run ${pkgs.bash}/bin/bash -c '
        updated="$(${pkgs.jq}/bin/jq \
          '.preferredKeychain="linux-fallback"' \
          "${boxStore}")"
        echo "$${updated}" \
          >"${boxStore}"
      '

    '';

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
