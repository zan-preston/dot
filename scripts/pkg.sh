usage() {
  cat >&2 <<'USAGE'
usage: pkg add|rm [--nix|--brew|--cask] [--set SET] [--no-commit] NAME...
USAGE
  exit 2
}

[ $# -ge 1 ] || usage
action=$1
shift
case $action in
  add | rm) ;;
  *) usage ;;
esac

kind=""
set_name=""
commit=1
names=()
while [ $# -gt 0 ]; do
  case $1 in
    --nix) kind=nix ;;
    --brew) kind=brew ;;
    --cask) kind=cask ;;
    --set)
      [ $# -ge 2 ] || usage
      set_name=$2
      shift
      ;;
    --no-commit) commit=0 ;;
    -*) usage ;;
    *) names+=("$1") ;;
  esac
  shift
done
[ ${#names[@]} -gt 0 ] || usage

for n in "${names[@]}"; do
  if ! [[ $n =~ ^[A-Za-z0-9_][A-Za-z0-9_.+@-]*$ ]]; then
    echo "invalid package name: $n" >&2
    exit 2
  fi
done

root=${DOT_ROOT:-$(git rev-parse --show-toplevel)}
interactive=0
if [ -t 0 ] && [ -t 1 ]; then
  interactive=1
fi

if [ -z "$kind" ]; then
  if [ "$interactive" = 1 ]; then
    kind=$(gum choose nix brew cask)
  else
    kind=nix
  fi
fi

case $kind in
  nix)
    rel=packages/nix.json
    if [ -z "$set_name" ]; then
      if [ "$interactive" = 1 ] && [ "$action" = add ]; then
        set_name=$(jq -r 'keys[]' "$root/$rel" | gum choose)
      elif [ "$action" = add ]; then
        set_name=core
      fi
    fi
    if [ -n "$set_name" ] && ! jq -e --arg s "$set_name" 'has($s)' "$root/$rel" >/dev/null; then
      echo "unknown set '$set_name'; available: $(jq -r 'keys | join(", ")' "$root/$rel")" >&2
      exit 1
    fi
    ;;
  brew | cask)
    rel=packages/brew.json
    if [ -n "$set_name" ]; then
      echo "warning: --set is ignored for $kind" >&2
    fi
    if [ "$kind" = brew ]; then set_name=brews; else set_name=casks; fi
    ;;
esac
file=$root/$rel

validate() {
  local n=$1
  case $kind in
    nix)
      local system res
      system=$(nix --extra-experimental-features 'nix-command flakes' config show system)
      res=$(nix --extra-experimental-features 'nix-command flakes' eval --inputs-from "$root" \
        --apply "p: p.lib.hasAttrByPath (p.lib.splitString \".\" \"$n\") p" \
        "nixpkgs#legacyPackages.$system" 2>/dev/null || true)
      [ "$res" = true ]
      ;;
    brew) curl -fsS -o /dev/null "https://formulae.brew.sh/api/formula/$n.json" 2>/dev/null ;;
    cask) curl -fsS -o /dev/null "https://formulae.brew.sh/api/cask/$n.json" 2>/dev/null ;;
  esac
}

write() {
  jq --indent 2 "$@" "$file" >"$file.tmp"
  mv "$file.tmp" "$file"
}

for n in "${names[@]}"; do
  if [ "$action" = add ]; then
    if ! validate "$n"; then
      echo "$n: not found in $kind index" >&2
      exit 1
    fi
    write --arg s "$set_name" --arg n "$n" '.[$s] = ((.[$s] + [$n]) | unique)'
  else
    if [ -n "$set_name" ]; then
      found=$(jq --arg s "$set_name" --arg n "$n" '(.[$s] | index($n)) != null' "$file")
    else
      found=$(jq --arg n "$n" 'any(.[]; index($n) != null)' "$file")
    fi
    if [ "$found" != true ]; then
      echo "$n not found" >&2
      exit 1
    fi
    if [ -n "$set_name" ]; then
      write --arg s "$set_name" --arg n "$n" '.[$s] -= [$n]'
    else
      write --arg n "$n" 'map_values(. - [$n])'
    fi
  fi
done

if git -C "$root" diff --quiet -- "$rel"; then
  echo "no changes"
  exit 0
fi

if [ "$commit" = 1 ]; then
  if [ "$action" = add ]; then verb=add; else verb=remove; fi
  if [ "$kind" = nix ]; then
    where="nix${set_name:+/$set_name}"
  else
    where="brew/$set_name"
  fi
  joined=$(printf '%s, ' "${names[@]}")
  joined=${joined%, }
  git -C "$root" add -- "$rel"
  git -C "$root" commit -q -m "pkgs: $verb $joined ($where)" -- "$rel"
  git -C "$root" log -1 --format='committed: %s'
else
  echo "updated $rel"
fi
