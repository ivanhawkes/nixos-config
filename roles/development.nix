{ pkgs, inputs, ... }: {
  imports = [ ../modules/nixos/codex.nix ];
  virtualisation.docker.enable = true;

  # VS Code extensions ship binaries built for generic Linux (CodeLLDB's adapter, the C/C++
  # extension's debugger); nix-ld gives them a loader and the common libraries they link.
  programs.nix-ld.enable = true;

  # Profiling and debugging one's own processes: perf may sample them, kernel time included (the
  # default refuses an ordinary user), and gdb may attach to a running one, not only to its children.
  boot.kernel.sysctl = {
    "kernel.perf_event_paranoid" = 1;
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    # Git and GitHub CLI for version control and repository management.
    git
    git-lfs
    gh

    # LazyGit for an enhanced Git experience on the command line.
    lazygit

    # Claude Code from sadjow/claude-code-nix, which tracks upstream releases faster than nixpkgs.
    inputs.claude-code-nix.packages.${pkgs.stdenv.hostPlatform.system}.claude-code

    # Claude Code requires bubblewrap and socat for sandboxing.
    bubblewrap
    socat

    # Pi Coding Agent - simple, light, customise for the project.
    pi-coding-agent

    # Bring worktrunk into the project.
    worktrunk

    # Go programming language.
    go

    # Useful command-line utilities for searching, filtering, and viewing files.
    ripgrep
    fd
    fzf
    bat
    eza
    tree
    jq
    yq-go

    # Record the terminal and produce video from it.
    asciinema
    asciinema-agg
    ffmpeg
    # Author .ass subtitles to burn in with ffmpeg's ass filter.
    aegisub

    # Docker Compose for managing multi-container Docker applications.
    docker-compose
  ];

  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
    # sandbox.enabled and sandbox.filesystem.allowWrite live in ~/.claude/settings.json, so
    # /sandbox can change them; managed settings would override it. allowWrite there: Xvfb needs
    # all of /tmp for its lock and socket, and Manifest is the sibling repository Jettison
    # sessions edit.

    # Xvfb's listening socket and the ssh agent (for git push) are Unix sockets; any socket is allowed.
    sandbox.network.allowAllUnixSockets = true;
    # git push over ssh.
    sandbox.network.allowedDomains = [
      "github.com"
      "release-assets.githubusercontent.com"
    ];
  };

  home-manager.users.ivan.imports = [ ../users/ivan/home/development.nix ];
}
