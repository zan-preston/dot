{
  host,
  lib,
  pkgs,
  ...
}:
lib.mkIf host.workMachine {
  home.packages = [
    (pkgs.google-cloud-sdk.withExtraComponents [pkgs.google-cloud-sdk.components.gke-gcloud-auth-plugin])
  ];
}
