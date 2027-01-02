{
  description = "NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tidalcycles = {
      url = "github:mitchmindtree/tidalcycles.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    herdr-nix.url = "github:herdrdev/herdr-nix";
    hermes-agent.url = "github:NousResearch/hermes-agent";
    epimelios = {
      url = "github:nettzsu/epimelios";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    kverd = {
      url = "path:/home/nettzsu/projects/kverd";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    site = {
      url = "github:nettzsu/nettzsu-web";
      flake = false;
    };
  };

  outputs =
    inputs@{ nixpkgs, home-manager, niri, stylix, musnix, hermes-agent, sops-nix, ... }:
    {
      nixosConfigurations = {
        gestirn = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/gestirn/configuration.nix
            hermes-agent.nixosModules.default
            sops-nix.nixosModules.sops
          ];
        };
        nykr = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
	  specialArgs = { inherit inputs; };
          modules = [
            ./configuration.nix
	    ./modules/noctalia.nix
	    niri.nixosModules.niri
	    stylix.nixosModules.stylix
            musnix.nixosModules.musnix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.nettzsu = ./home.nix;
	      home-manager.backupFileExtension = "backup";
            }
          ];
        };
      };
      templates = {
        rust = {
          path = ./templates/rust;
          description = "Rust dev shell";
        };
        cpp = {
          path = ./templates/cpp;
          description = "C++ dev shell";
        };
        c = {
          path = ./templates/c;
          description = "C dev shell";
        };
      };
    };
}
