# Packages tracked from GitHub releases. Versions/hashes live in releases.json
# and are bumped by `update-releases` (see scripts/).
final: prev: let
  inherit (final) lib;
  releases = lib.importJSON ./releases.json;
  urlOf = r: "https://github.com/${r.repo}/releases/download/${r.tagPrefix}${r.version}/${lib.replaceStrings ["{version}"] [r.version] r.asset}";
  # Only override when the release is newer than nixpkgs, so nixpkgs catching up is never a downgrade.
  newer = name: lib.versionOlder prev.${name}.version releases.${name}.version;
in {
  aerospace =
    if newer "aerospace"
    then
      prev.aerospace.overrideAttrs (_: {
        inherit (releases.aerospace) version;
        src = final.fetchzip {
          url = urlOf releases.aerospace;
          hash = releases.aerospace.hash;
        };
      })
    else prev.aerospace;
}
