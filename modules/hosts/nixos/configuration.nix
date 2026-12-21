{
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ../../system/extra.nix
    ../../system/pentest.nix
    ../../system/fpv.nix
    # ../../system/xmpp.nix
    ./hardware-configuration.nix
  ];

  # Fast EFI bootloader and low-latency Zen kernel
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      timeout = 1;
      efi.canTouchEfiVariables = true;
    };

    kernelPackages = pkgs.linuxPackages_zen;

    # Parallel systemd initrd and Early KMS for AMD GPU
    initrd = {
      kernelModules = [ "amdgpu" ];
    };

    # Mount /tmp in RAM (tmpfs) for fast builds and reduced NVMe wear
    tmp = {
      useTmpfs = true;
      tmpfsSize = "50%";
    };

    kernelParams = [ "amd_pstate=active" ];

    kernel.sysctl = {
      # Memory & zram tuning
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0; # Read 1 page at a time (zero read-ahead overhead on zram)
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
      "vm.dirty_background_ratio" = 5;
      "vm.dirty_ratio" = 10;

      # Low-latency networking (TCP BBR + Fair Queueing)
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
      "net.ipv4.tcp_fastopen" = 3;
    };
  };

  # eBPF userspace scheduler optimized for low latency and interactivity
  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_lavd";
  };

  # Prevent waiting for network on boot
  systemd.services.NetworkManager-wait-online.enable = false;

  # AMD Hardware, Power, and Graphics (VA-API / Vulkan)
  services.power-profiles-daemon.enable = true;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  environment.sessionVariables = {
    MESA_SHADER_CACHE_MAX_SIZE = "4G";
  };

  # NVMe optimization (disable unnecessary kernel I/O scheduling on NVMe queues)
  fileSystems."/".options = [ "noatime" ];
  services.fstrim.enable = true;
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
  '';

  # Low-latency RAM compression (lz4) + OOM protection
  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 50;
    priority = 100;
  };

  # Keep disk swap at lowest priority (reserved strictly for hibernation/overflow)
  swapDevices = lib.mkForce [
    {
      device = "/dev/disk/by-uuid/dba03ad9-c3ac-47f2-81f6-a5e0c614801e";
      priority = 0;
    }
  ];

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
  };

  # Network and Localization
  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
  };

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";

  # User and Session Permissions
  security.polkit.enable = true;
  users.users.parrvx = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGvVe2XbuMdkYVMG5k9e9oQ2+RS3jXu1CUSiE53cJejk nix-on-droid@localhost"
    ];
  };

  # System, log, and Nix Store optimization
  environment.defaultPackages = lib.mkForce [ ];
  documentation = {
    enable = false;
    nixos.enable = false;
    man.enable = false;
    info.enable = false;
  };

  services.journald.settings.Journal = {
    SystemMaxUse = "100M";
    MaxRetentionSec = "7day";
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      max-jobs = "auto";
      cores = 0;
      builders-use-substitutes = true;
      keep-outputs = true;
      keep-derivations = true;
    };
    optimise.automatic = true;
  };

  system.stateVersion = "26.05";
}
