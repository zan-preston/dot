root=${DOT_ROOT:-$(git rev-parse --show-toplevel)}
file=$root/overlays/releases.json

auth=()
if [ -n "${GITHUB_TOKEN:-}" ]; then
  auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

while read -r name; do
  repo=$(jq -r --arg n "$name" '.[$n].repo' "$file")
  prefix=$(jq -r --arg n "$name" '.[$n].tagPrefix' "$file")
  asset=$(jq -r --arg n "$name" '.[$n].asset' "$file")
  version=$(jq -r --arg n "$name" '.[$n].version' "$file")

  tag=$(curl -fsS "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest" | jq -r .tag_name)
  new=${tag#"$prefix"}

  if [ "$new" = "$version" ]; then
    echo "$name: up to date ($version)"
    continue
  fi

  url="https://github.com/$repo/releases/download/$tag/${asset//\{version\}/$new}"
  hash=$(nix --extra-experimental-features 'nix-command flakes' store prefetch-file --unpack --json "$url" | jq -r .hash)

  jq --indent 2 --arg n "$name" --arg v "$new" --arg h "$hash" \
    '.[$n].version = $v | .[$n].hash = $h' "$file" >"$file.tmp"
  mv "$file.tmp" "$file"
  echo "$name: $version -> $new"
done < <(jq -r 'keys[]' "$file")
