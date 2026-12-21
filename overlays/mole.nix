# Built from source at the release tag pinned in releases.json
# (version, source hash and vendorHash are bumped by `update-releases`).
final: prev: let
  r = final.lib.importJSON ./releases.json;
  mole = r.mole;
  repo = final.lib.splitString "/" mole.repo;
in {
  mole = final.buildGoModule {
    pname = "mole";
    inherit (mole) version vendorHash;
    src = final.fetchFromGitHub {
      owner = builtins.elemAt repo 0;
      repo = builtins.elemAt repo 1;
      rev = "${mole.tagPrefix}${mole.version}";
      hash = mole.hash;
    };
    proxyVendor = true;
    # upstream tests shell out to ps/netstat/hostname, unavailable in the sandbox
    doCheck = false;
    subPackages = ["cmd/analyze" "cmd/status"];
    postInstall = ''
      mkdir -p $out/bin $out/lib
      cp $src/mole $out/bin/mole
      chmod +x $out/bin/mole
      cp $src/bin/clean.sh $out/bin/clean.sh
      cp $src/bin/optimize.sh $out/bin/optimize.sh
      cp $src/bin/purge.sh $out/bin/purge.sh
      chmod +x $out/bin/clean.sh
      chmod +x $out/bin/optimize.sh
      chmod +x $out/bin/purge.sh
      cp -r $src/lib/* $out/lib/
      sed -i "s|SCRIPT_DIR=.*|SCRIPT_DIR=\"$out\"|" $out/bin/mole
      ln -sf $out/bin/analyze $out/bin/analyze.sh
      ln -sf $out/bin/status $out/bin/status.sh
      ln -sf $out/bin/analyze $out/lib/analyze.sh
      ln -sf $out/bin/status $out/lib/status.sh
    '';
    meta.platforms = final.lib.platforms.darwin;
  };
}
