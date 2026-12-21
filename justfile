# The switch/build/install-nix recipes originate from https://github.com/ereslibre/homelab
user := env_var('USER')
host := "$(hostname -s)"
defaultUserAtHost := user + '@' + host

switch userAtHost=defaultUserAtHost:
  nix run . -- switch --flake .#{{userAtHost}}

build userAtHost=defaultUserAtHost:
  nix run . -- build --flake .#{{userAtHost}}

news userAtHost=defaultUserAtHost:
  nix run . -- news --flake .#{{userAtHost}}

install-nix:
  curl -L https://nixos.org/nix/install | sh

fmt:
  nix fmt .

darwin-build host=host:
  nix run --extra-experimental-features nix-command --extra-experimental-features flakes nix-darwin -- build --flake .#{{host}}

darwin-switch host=host:
  sudo nix run --extra-experimental-features nix-command --extra-experimental-features flakes nix-darwin -- switch --flake .#{{host}}

update:
  nix run .#update

pkg *args:
  nix run .#pkg -- {{args}}
