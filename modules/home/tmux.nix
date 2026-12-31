{ ... }: {
  # ── tmux Terminal Multiplexer (Catppuccin Mocha) ──
  programs.tmux = {
    enable = true;
    mouse = true;

    # Unlike tmux-256color, known to the older and embedded machines ivan logs into.
    terminal = "screen-256color";

    # The default socket under /run/user is deleted at logout, which would
    # orphan sessions when an ssh connection drops.
    secureSocket = false;

    extraConfig = ''
      # Pass the exact theme colours through to Alacritty.
      set -as terminal-features ",xterm-256color:RGB"

      # A default background keeps Alacritty's transparency behind the bar.
      set -g status-style "fg=#cdd6f4,bg=default"
      set -g status-left "#[fg=#1e1e2e,bg=#cba6f7,bold] #S #[default] "
      set -g status-left-length 30
      set -g window-status-format " #I:#W#F "
      set -g window-status-style "fg=#cdd6f4,bg=#313244"
      set -g window-status-current-format " #I:#W#F "
      set -g window-status-current-style "fg=#1e1e2e,bg=#89b4fa,bold"

      # The bar starts hidden; Ctrl-b b shows or hides it.
      set -g status off
      bind b set status

      set -g pane-border-style "fg=#313244"
      set -g pane-active-border-style "fg=#cba6f7"
      set -g message-style "fg=#cdd6f4,bg=#313244"
      set -g message-command-style "fg=#cdd6f4,bg=#313244"
      set -g mode-style "fg=#1e1e2e,bg=#f5e0dc"
    '';
  };
}
