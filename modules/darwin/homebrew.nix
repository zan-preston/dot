{
  config,
  host,
  inputs,
  lib,
  pkgs,
  ...
}: let
  brew = lib.importJSON ../../packages/brew.json;
in {
  nix-homebrew = {
    # Nix installs and pins brew itself
    enable = true;
    user = host.username;
    enableRosetta = pkgs.stdenv.hostPlatform.isAarch64;
    autoMigrate = true;
    # taps come only from flake inputs, so brew cannot drift
    mutableTaps = false;
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
  };

  homebrew = {
    enable = true;
    taps = builtins.attrNames config.nix-homebrew.taps;
    inherit (brew) brews casks;
    onActivation = {
      # tap contents move with `nix flake update`
      autoUpdate = false;
      upgrade = true;
      # entries removed from packages/brew.json are uninstalled on next apply
      cleanup = "zap";
    };
  };
}
