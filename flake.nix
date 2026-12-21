{
  description = "NixOS User Configuration";

  nixConfig = {
  };

  inputs = {

    # Flake Utils
    systems.url = "github:nix-systems/x86_64-linux";
    flake-parts.url = "github:hercules-ci/flake-parts";
    nix-flake-tests.url = "github:antifuchs/nix-flake-tests";
    nixtest.url = "gitlab:TECHNOFAB/nixtest?dir=lib";

    # Nixpkgs itself
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Nix Utils
    fromJsonSchema = {
      url = "github:friedow/fromJsonSchema";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    typenix = {
      url = "github:ryanrasti/typenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Frameworks
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    system-manager = {
      url = "github:numtide/system-manager/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Resources
    erosanix = {
      url = "github:emmanuelrosa/erosanix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-ruby = {
      url = "github:bobvanderlinden/nixpkgs-ruby";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-jetbrains-plugins = {
      url = "github:theCapypara/nix-jetbrains-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Applications
    nix-gui = {
      url = "github:nix-gui/nix-gui";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    optnix = {
      url = "sourcehut:~watersucks/optnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-tree = {
      url = "github:utdemir/nix-tree";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-output-monitor = {
      url = "github:maralorn/nix-output-monitor";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
    dix = {
      url = "github:manic-systems/dix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    manix = {
      url = "github:mlvzk/manix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nh = {
      url = "github:nix-community/nh";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs =
    inputs @ { self, nixpkgs, flake-parts, home-manager, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import inputs.systems;

      imports = [
      ];

      flake = {

#        homeConfigurations.default = self.homeConfigurations.${system};

        #######################################################################
        # Expose overlays
        overlays = {
          default                = import ./overlays/default.nix;
          allow-unfree           = import ./overlays/allow-unfree.nix;
          allow-unfree-jetbrains = import ./overlays/allow-unfree-jetbrains.nix;
          git-libsecret          = import ./overlays/git-libsecret.nix;
          snowflake-cli          = import ./overlays/snowflake-cli.nix;
          tflint                 = import ./overlays/tflint.nix;
        };

        #######################################################################
        # Exposing the config directly as modules.
        nixosModules.default = ./modules;

        #######################################################################
#        templates = ./templates; # TODO: fix this.

      };

      perSystem = { system, ... }: {

        # Consistent 'pkgs' flake module argument across systems.
        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          overlays = [
#            self.overlays.lib
          ];
        };

      };

    };

}
