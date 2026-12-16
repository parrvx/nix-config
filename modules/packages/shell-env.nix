{
  pkgs,
  lib ? pkgs.lib,
  theme,
  ...
}:
let
  cliPackages = with pkgs; [
    skim
    fd
    bat
    ripgrep
    zoxide
    carapace
    yazi
    gawk
  ];

  cliBinPath = lib.makeBinPath cliPackages;

  initScript = pkgs.writeText "nixos-shell-init.sh" ''
    export PATH="${cliBinPath}:$PATH"
    export EDITOR="hx"
    export VISUAL="hx"
    export BROWSER="qutebrowser"

    # DedSec theme & previews for Skim (sk)
    export SKIM_DEFAULT_OPTIONS=" \
      --height 45% --layout=reverse --border rounded \
      --color=bg+:${theme.bgAlt},bg:${theme.bg},spinner:${theme.cyan},hl:${theme.magenta} \
      --color=fg:${theme.fg},header:${theme.cyan},info:${theme.violet},pointer:${theme.magenta} \
      --color=marker:${theme.mint},fg+:${theme.fg},prompt:${theme.cyan},hl+:${theme.magenta}"

    export SKIM_DEFAULT_COMMAND="fd --type f --hidden --follow --exclude .git"
    export SKIM_CTRL_T_COMMAND="$SKIM_DEFAULT_COMMAND"
    export SKIM_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :300 {} 2>/dev/null || cat {}'"

    export SKIM_ALT_C_COMMAND="fd --type d --hidden --follow --exclude .git"
    export SKIM_ALT_C_OPTS="--preview 'ls -la --color=always {}'"

    export SKIM_CTRL_R_OPTS="--preview 'echo {}' --preview-window down:3:hidden:wrap --bind '?:toggle-preview'"

    # Tool integrations
    eval "$(${pkgs.zoxide}/bin/zoxide init bash)"
    eval "$(${pkgs.carapace}/bin/carapace _carapace bash)"
    eval "$(${pkgs.skim}/bin/sk --shell bash --shell-bindings)"

    # Aliases & Yazi wrapper
    alias l="ls -la --color=auto"
    alias fzf="sk"
    alias ..="cd .."
    alias ...="cd ../.."
    alias rb="cd ~/nix-config && nh os switch -H nixos && nh home switch -c parrvx@nixos"
    alias nfmt="cd ~/nix-config && nix fmt . && nix flake check . && git add ."

    function y() {
      local tmp cwd
      tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
      command yazi "$@" --cwd-file="$tmp"
      IFS= read -r -d "" cwd < "$tmp"
      [ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd" || builtin true
      command rm -f -- "$tmp"
    }
  '';
in
{
  packages = cliPackages;
  binPath = cliBinPath;
  inherit initScript;
}
