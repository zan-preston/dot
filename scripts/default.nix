{pkgs}: rec {
  update-releases = pkgs.writeShellApplication {
    name = "update-releases";
    # `nix` is expected on PATH (host or CI)
    runtimeInputs = with pkgs; [curl jq git];
    text = builtins.readFile ./update-releases.sh;
  };
  update = pkgs.writeShellApplication {
    name = "update";
    runtimeInputs = [pkgs.git update-releases];
    text = ''
      cd "$(git rev-parse --show-toplevel)"
      nix flake update
      update-releases
    '';
  };
  pkg = pkgs.writeShellApplication {
    name = "pkg";
    # jq programs contain $vars that must not expand in the shell
    excludeShellChecks = ["SC2016"];
    runtimeInputs = with pkgs; [curl jq git gum];
    text = builtins.readFile ./pkg.sh;
  };
}
