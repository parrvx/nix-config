{
  pkgs,
  shellEnv,
  theme,
  ...
}:
let
  # ~/.bashrc already sources shellEnv.initScript via Home Manager.
  # Fall back to sourcing it directly only if ~/.bashrc does not exist (e.g., isolated environments).
  tmuxBashRc = pkgs.writeText "tmux-bashrc" ''
    [ -f /etc/bashrc ] && source /etc/bashrc
    if [ -f ~/.bashrc ]; then
      source ~/.bashrc
    else
      source ${shellEnv.initScript}
    fi
  '';

  tmuxSessionizer = pkgs.writeShellScriptBin "tmux-sk-switch" ''
    TARGET=$(tmux list-windows -a -F "#{session_name}:#{window_index} - #{window_name} (#{pane_current_path})" \
      | sk --reverse --border rounded --prompt="  Tmux Switch: " \
      | awk '{print $1}')
    if [ -n "$TARGET" ]; then
      tmux switch-client -t "$TARGET"
    fi
  '';

  tmuxConf = pkgs.writeText "tmux.conf" ''
    set -g default-shell ${pkgs.bashInteractive}/bin/bash
    set -g default-command "${pkgs.bashInteractive}/bin/bash --rcfile ${tmuxBashRc} -i"
    set -g default-terminal "xterm-256color"
    set -ga terminal-overrides ",xterm-256color:Tc"

    set-environment -g PATH "${shellEnv.binPath}:/run/current-system/sw/bin:/etc/profiles/per-user/$USER/bin"

    # DedSec visual theme
    set -g status-position top
    set -g status-style "bg=${theme.bg},fg=${theme.fg}"
    set -g status-left " #[bold]#[fg=${theme.magenta}]#S  "
    set -g status-right "#[fg=${theme.fg}]%H:%M #[fg=${theme.cyan}] "
    set -g window-status-format " #I:#W "
    set -g window-status-style "fg=${theme.fgMuted}"
    set -g window-status-current-format " #[bold]#I:#W* "
    set -g window-status-current-style "bg=${theme.cyan},fg=${theme.bg}"
    set -g pane-border-style "fg=${theme.bgSel}"
    set -g pane-active-border-style "fg=${theme.cyan}"
    set -g mode-style "bg=${theme.magenta},fg=${theme.bg},bold"
    set -g message-style "bg=${theme.bgAlt},fg=${theme.cyan}"

    # Usability & RAM efficiency
    set -g mouse on
    set -g mode-keys vi
    set -g base-index 1
    set -g pane-base-index 1
    set -g renumber-windows on
    set -g history-limit 5000
    set -s escape-time 0
    set -g clock-mode-style 24

    # Intuitive splits preserving the current working directory
    bind | split-window -h -c "#{pane_current_path}"
    bind - split-window -v -c "#{pane_current_path}"
    bind c new-window -c "#{pane_current_path}"

    # Vim-style pane navigation (Prefix + h/j/k/l)
    bind h select-pane -L
    bind j select-pane -D
    bind k select-pane -U
    bind l select-pane -R

    # Quick session/window switcher with Skim (Prefix + f)
    bind f display-popup -E -w 70% -h 50% "${tmuxSessionizer}/bin/tmux-sk-switch"

    # Vi-style copy mode integrated with Wayland clipboard
    bind -T copy-mode-vi v send-keys -X begin-selection
    bind -T copy-mode-vi y send-keys -X copy-pipe-and-cancel "wl-copy"
  '';

  tmuxWithConfig = pkgs.symlinkJoin {
    name = "tmux-configured";
    paths = [ pkgs.tmux ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/tmux \
        --add-flags "-f ${tmuxConf}" \
        --prefix PATH : ${shellEnv.binPath}
    '';
  };
in
tmuxWithConfig.overrideAttrs (oa: {
  meta = (oa.meta or { }) // {
    description = "Customized Tmux terminal multiplexer with Skim integration";
    mainProgram = "tmux";
  };
})
