{
  host,
  lib,
  pkgs,
  ...
}: let
  sets = lib.importJSON ../../packages/nix.json;
  resolve = map (n:
    lib.attrByPath (lib.splitString "." n)
    (throw "packages/nix.json: '${n}' is not a nixpkgs attribute")
    pkgs);
in {
  home.packages = lib.unique (
    resolve sets.core
    ++ resolve sets.dev
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin (resolve sets.darwin)
    ++ lib.optionals host.workMachine (resolve sets.work)
  );
}
