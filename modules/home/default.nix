{host, ...}: {
  imports = [./packages.nix ./tmux.nix ./work.nix];
  nixpkgs.overlays = import ../../overlays;
  nixpkgs.config.allowUnfree = true;
  home = {inherit (host) username homeDirectory stateVersion;};
}
