{
  workMachine
}: {pkgs, ...}: let
  dev-tools = with pkgs; [
#    coursier
#    scala-cli
#    sbt
    go
#    nodejs_18
     nodejs
    cargo
  ];
  core-tools = with pkgs; [
    act
    bat
    bitwarden-cli
    claude-code
    colordiff
    coreutils
    cmake
    curl
    docker
    dust
    fd
    ffmpeg
    fm-go
    fx
    fzf
    gh
    # ghostty
    git
    glab
    glib
    glibtool
    glow
    gnupg
    gnutls
    graphicsmagick
    gum
    home-manager
    htop
    imagemagick
    jira-cli-go
    jq
    jqp
    keychain
    llmfit
    lua51Packages.lua
    lua51Packages.luarocks
    luaPackages.tree-sitter-cli
    neovim
    nmap
    obsidian
    ollama
    omp
    opencode
    pandoc
    podman-tui
    #qutebrowser
    ripgrep
    sniffnet
    sshuttle
    starship
    tree
    uv
    watch
    wezterm
    yt-dlp
    zellij
    zsh
  ];
in {
  home.packages =
    core-tools
    ++ dev-tools;
}
