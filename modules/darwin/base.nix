{
  host,
  pkgs,
  ...
}: {
  system.stateVersion = 5;
  system.primaryUser = host.username;
  nix.package = pkgs.nix;
  nix.settings = {
    experimental-features = "nix-command flakes";
    trusted-users = [host.username];
  };
  programs.zsh.enable = true;
}
