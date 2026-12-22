{
  pkgs,
  lib,
  myPkgs,
  ...
}:
{
  imports = [
    ../home/wm/river/system.nix
    ./autologin.nix
    ./wireguard.nix
  ];

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
  };

  # Low-latency RAM compression (zstd) + OOM protection
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  # Lightweight low-latency audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  # Automatic project environments
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Nix helper + automatic Garbage Collection (keeps last 3 generations > 4 days)
  programs.nh = {
    enable = true;
    flake = "/home/parrvx/nix-config";
    clean = {
      enable = true;
      extraArgs = "--keep-since 4d --keep 3";
    };
  };

  environment.systemPackages = with pkgs; [
    libnotify
    torsocks
  ];

  networking = {
    firewall.enable = true;

    # Secure fallback DNS (Quad9 and Cloudflare)
    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "1.1.1.1#cloudflare-dns.com"
    ];

    networkmanager = {
      enable = true;
      dns = "systemd-resolved";
      wifi = {
        scanRandMacAddress = false; # Prevents scan failures on Realtek/MediaTek drivers
        macAddress = "random"; # Randomizes MAC address when connecting to Wi-Fi networks
      };
      ethernet.macAddress = "random"; # Randomizes MAC address on wired connections
    };
  };

  # Encrypted DNS (DNS-over-TLS)
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "allow-downgrade";
      DNSOverTLS = "true";
      Cache = "true";
      CacheFromLocalhost = "true";
    };
  };

  # Background Tor service for use with torsocks or SOCKS5 proxy (127.0.0.1:9050)
  services.tor = {
    enable = true;
    client.enable = true;
  };

  systemd.services.tor.wantedBy = lib.mkForce [ ];

  # Allow wheel users to start/stop tor.service without password prompts
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "tor.service" &&
          subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';
}
