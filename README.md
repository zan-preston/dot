# Zan's Nix flake

Packages and configuration for [home-manager](https://github.com/nix-community/home-manager) and [nix-darwin](https://github.com/LnL7/nix-darwin).

Heavily ~~stolen~~ inspired by [ereslibre's](https://github.com/ereslibre/dotfiles/tree/b7b657cd802ba3ba138c3d05b23bdf02802924d9) dotfiles repo

## Layout

```
flake.nix              inputs and outputs only
hosts/default.nix      per-machine data (one entry per home-manager / darwin host)
lib/default.nix        mkHome / mkDarwin helpers
modules/home/          home-manager modules (packages, tmux, work, ...)
modules/darwin/        nix-darwin modules (base system, homebrew)
overlays/              package overlays (mole, GitHub-release pins)
packages/nix.json      nixpkgs packages, grouped in sets: core, dev, darwin, work
packages/brew.json     Homebrew formulae (brews) and casks
scripts/               dev-shell commands: pkg, update, update-releases
```

## Everyday use

| Task | Command |
| --- | --- |
| Apply home-manager config | `just switch` |
| Apply nix-darwin config (runs `sudo`) | `just darwin-switch` |
| Add / remove a package and commit | `just pkg add --nix jq`, `just pkg rm --cask maccy` (also `pkg` inside `nix develop`) |
| Update flake inputs and release pins | `just update` |
| Format | `just fmt` |

`pkg add|rm [--nix|--brew|--cask] [--set SET] [--no-commit] NAME...` validates the name against nixpkgs or the Homebrew index, edits the JSON in sorted order and commits only that file. Without `--nix/--brew/--cask`, it asks interactively (TTY) or defaults to `nix` / set `core`.

## Adding things

- **A host:** add an entry to `hosts/default.nix`. Use `homes` for home-manager and `darwins` for nix-darwin.
- **Configuration:** add a file under `modules/home/` or `modules/darwin/` and list it in that directory's `default.nix` imports. Modules receive `host` (the entry from `hosts/default.nix`) as an argument.
- **A package newer than nixpkgs:** add an entry to `overlays/releases.json` and an override in `overlays/releases.nix` mirroring `aerospace`, then run `just update`. The override only applies while it is newer than nixpkgs. Entry fields: `repo`, `tagPrefix`, optional `asset` (release download name with a `{version}` placeholder), and placeholder `version`/`hash`.
- **A Go package built from a release tag:** like `mole` (`overlays/mole.nix`). Omit `asset` so the tag's source archive is pinned, and add an empty `vendorHash` field so the updater maintains it too.

## Release tracking

`nix flake update` cannot see GitHub releases, so `just update` (and the scheduled GitHub Action, which opens a PR) runs `nix flake update` and then `update-releases`, which reads each entry in `overlays/releases.json`, finds the latest release and rewrites `version` and `hash`. For entries with a `vendorHash` (Go packages) it then builds the vendor derivation with a placeholder hash and records the real one; if that fails, the file is restored. `mole` is pinned this way.

## Homebrew

[nix-homebrew](https://github.com/zhaofengli/nix-homebrew) installs and pins Homebrew itself and takes the core and cask taps from flake inputs (taps are immutable). `packages/brew.json` is applied with `cleanup = "zap"`: removing an entry uninstalls it on the next `just darwin-switch`. Anything installed with `brew` by hand and not listed there is removed too.

## 2024-06-24 Rework

I reworked this matching the style mentioned above due to wanting to more easily extend my config between machines. I looked at a few examples, some of which used flake-parts, but in the end, I decided this was the simplest path for me to understand, maintain, and extend going forward.
