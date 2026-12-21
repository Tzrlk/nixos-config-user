{
  description = "Development environment config.";

  nixConfig = {
    pure-eval = false;
    experimental-features = [
      "flakes"
      "nix-command"
    ];
  };

  inputs = {

    # Core dependencies
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/x86_64-linux";
    nix-flake-tests.url = "github:antifuchs/nix-flake-tests";

    # Managers
    system-manager = {
      url = "github:numtide/system-manager/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Ugh
    nixpkgs-ruby = {
      url = "github:bobvanderlinden/nixpkgs-ruby";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-jetbrains-plugins = {
      url = "github:theCapypara/nix-jetbrains-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Extensions
    config-wsl = {
      url = "github:Tzrlk/nixos-config-wsl";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        system-manager.follows = "system-manager";
        home-manager.follows = "home-manager";
      };
    };
    config-user = {
      url = "github:Tzrlk/nixos-config-user";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        home-manager.follows = "home-manager";
        system-manager.follows = "system-manager";
        nixpkgs-ruby.follows = "nixpkgs-ruby";
        nix-jetbrains-plugins.follows = "nix-jetbrains-plugins";
      };
    };

  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      system-manager,
      config-user,
      config-wsl,
      ...
    }:
    let
      system = "x86_64-linux";
      username = "";
      hostname = "";

    in
    {

      #######################################################################
      # System config.
      systemModules.default = ./system;
      systemConfigs.${hostname} = system-manager.lib.makeSystemConfig {
        modules = [
          config-wsl.nixosModules.${system}
          self.nixosModules.system
          ({ _ }: {
          })
        ];
        extraSpecialArgs = {
          inherit system;
          inherit inputs;
        };
      };

      #######################################################################
      # Home config.
      nixosModules.home = ./home;
      homeConfigurations.${username} = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            # config-wsl.overlays.${system}
            (final: prev: {

              # Ensure all versions of gnome-keyring aren't using the wrapper scripts that
              # don't exist in this environment.
              gnome-keyring = prev.gnome-keyring.override {
                useWrappedDaemon = false;
              };

            })
          ];
        };
        modules = [
          config-user.nixosModules.${system}
          self.nixosModules.home
          ({ _ }: {
            home = {
              inherit username;
              stateVersion = "25.05";
              homeDirectory = "/home/${username}";
            };
          })
        ];
        extraSpecialArgs = {
          inherit system;
          inherit inputs;
        };
      };

    };
}
