{inputs}: {
  mkHome = host:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages.${host.system};
      extraSpecialArgs = {inherit host;};
      modules = [../modules/home];
    };
  mkDarwin = host:
    inputs.nix-darwin.lib.darwinSystem {
      inherit (host) system;
      specialArgs = {inherit host inputs;};
      modules = [inputs.nix-homebrew.darwinModules.nix-homebrew ../modules/darwin];
    };
}
