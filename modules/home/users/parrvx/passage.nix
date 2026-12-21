{
  config,
  pkgs,
  lib,
  ...
}:
let
  ageKeyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
  passageDir = "${config.home.homeDirectory}/.passage";

  passageMenu = pkgs.writeShellScriptBin "passage-menu" ''
    export PASSAGE_AGE_KEY_FILE="${ageKeyFile}"
    export PASSAGE_DIR="${passageDir}"

    export PATH="${
      lib.makeBinPath [
        pkgs.passage
        pkgs.fuzzel
        pkgs.wl-clipboard-rs
        pkgs.libnotify
        pkgs.findutils
        pkgs.gnused
      ]
    }:$PATH"

    if [ ! -d "$PASSAGE_DIR" ]; then
      notify-send -u critical "Passage" "Vault directory not found at $PASSAGE_DIR"
      exit 1
    fi

    SECRET=$(find "$PASSAGE_DIR" -type f -name "*.age" \
      | sed "s|^$PASSAGE_DIR/||; s|\.age$||" \
      | sort \
      | fuzzel --dmenu -p "  Passage: ")

    if [ -n "$SECRET" ]; then
      passage -c "$SECRET"
      notify-send "Passage" "Secret '$SECRET' copied to clipboard (clears in 45s)"
    fi
  '';
in
{
  home.packages = with pkgs; [
    passage
    age
    passageMenu
  ];

  # Global environment variables for CLI tools (Bash, Tmux, scripts)
  home.sessionVariables = {
    PASSAGE_AGE_KEY_FILE = ageKeyFile;
    PASSAGE_DIR = passageDir;
  };

  # Systemd user SSH agent with automatic 1-hour key expiration
  services.ssh-agent = {
    enable = true;
    defaultMaximumIdentityLifetime = 3600;
  };

  # Hardened declarative SSH client configuration (~/.ssh/config)
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings."*" = {
      ForwardAgent = false;
      AddKeysToAgent = "yes";
      Compression = false;
      ServerAliveInterval = 60;
      ServerAliveCountMax = 3;
      HashKnownHosts = true;
      IdentitiesOnly = true;
      UserKnownHostsFile = "~/.ssh/known_hosts";
      ControlMaster = "auto";
      ControlPath = "~/.ssh/cm-%r@%h:%p";
      ControlPersist = "10m";
    };

    # Example dedicated host block (uncomment and customize as needed):
    # settings."github.com" = {
    #   HostName = "github.com";
    #   User = "git";
    #   IdentityFile = "~/.ssh/id_ed25519";
    # };
  };
}
