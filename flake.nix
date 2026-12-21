{
  description = "Zan's Nix flake: packages and configuration for home-manager and nix-darwin";

  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = inputs @ {
    nixpkgs,
    flake-utils,
    home-manager,
    ...
  }: let
    dot = import ./lib {inherit inputs;};
    hosts = import ./hosts;
  in
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      scripts = import ./scripts {inherit pkgs;};
    in {
      formatter = pkgs.alejandra;
      checks.fmt =
        pkgs.runCommand "fmt-check" {nativeBuildInputs = [pkgs.alejandra];}
        "alejandra --check ${./.} && touch $out";
      devShells.default = pkgs.mkShell {
        packages = [pkgs.alejandra pkgs.just pkgs.jq] ++ builtins.attrValues scripts;
      };
      packages = scripts;
      # nixpkgs with this flake's overlays; `update-releases` builds from here
      legacyPackages = import nixpkgs {
        inherit system;
        overlays = import ./overlays;
        config = {
          allowUnfree = true;
          allowUnsupportedSystem = true;
        };
      };
      apps.default = {
        type = "app";
        program = "${home-manager.packages.${system}.default}/bin/home-manager";
      };
    })
    // {
      homeConfigurations = nixpkgs.lib.mapAttrs (_: dot.mkHome) hosts.homes;
      darwinConfigurations = nixpkgs.lib.mapAttrs (_: dot.mkDarwin) hosts.darwins;
      overlays.default = nixpkgs.lib.composeManyExtensions (import ./overlays);
    };
}
