root=${DOT_ROOT:-$(git rev-parse --show-toplevel)}
file=$root/overlays/releases.json
nix_cmd=(nix --extra-experimental-features 'nix-command flakes')

auth=()
if [ -n "${GITHUB_TOKEN:-}" ]; then
  auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

# set_field NAME KEY VALUE: rewrite one string field in releases.json
set_field() {
  jq --indent 2 --arg n "$1" --arg k "$2" --arg v "$3" '.[$n][$k] = $v' "$file" >"$file.tmp"
  mv "$file.tmp" "$file"
}

while read -r name; do
  field() { jq -r --arg n "$name" --arg k "$1" '.[$n][$k] // empty' "$file"; }
  repo=$(field repo)
  prefix=$(field tagPrefix)
  asset=$(field asset)
  version=$(field version)

  tag=$(curl -fsS "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest" | jq -r .tag_name)
  new=${tag#"$prefix"}

  if [ "$new" = "$version" ]; then
    echo "$name: up to date ($version)"
    continue
  fi

  # With an `asset`, pin that release download; without one, pin the tag's source archive.
  if [ -n "$asset" ]; then
    url="https://github.com/$repo/releases/download/$tag/${asset//\{version\}/$new}"
  else
    url="https://github.com/$repo/archive/refs/tags/$tag.tar.gz"
  fi
  hash=$("${nix_cmd[@]}" store prefetch-file --unpack --json "$url" | jq -r .hash)

  cp "$file" "$file.bak"
  set_field "$name" version "$new"
  set_field "$name" hash "$hash"

  # Go packages: vendorHash can only be learned from a failed build with a fake hash.
  if jq -e --arg n "$name" '.[$n] | has("vendorHash")' "$file" >/dev/null; then
    set_field "$name" vendorHash "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
    system=$("${nix_cmd[@]}" config show system)
    log=$("${nix_cmd[@]}" build --no-link "$root#legacyPackages.$system.$name.goModules" 2>&1 || true)
    vendor=$(grep -oE 'got: +sha256-[A-Za-z0-9+/=]+' <<<"$log" | awk '{print $2}' | head -n1 || true)
    if [ -z "$vendor" ]; then
      echo "$name: could not determine vendorHash; build output:" >&2
      echo "$log" >&2
      mv "$file.bak" "$file"
      exit 1
    fi
    set_field "$name" vendorHash "$vendor"
  fi

  rm -f "$file.bak"
  echo "$name: $version -> $new"
done < <(jq -r 'keys[]' "$file")
