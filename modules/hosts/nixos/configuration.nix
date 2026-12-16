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
    ./hardware-configuration.nix
  ];

  # Fast EFI bootloader
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      timeout = 1;
      efi.canTouchEfiVariables = true;
    };

    kernelParams = [ "amd_pstate=active" ];

    kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
    };
  };

  # Prevents waiting for network on boot
  systemd.services.NetworkManager-wait-online.enable = false;

  # AMD Hardware, Power, and Graphics (VA-API / Vulkan)
  services.power-profiles-daemon.enable = true;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # NVMe optimization
  fileSystems."/".options = [ "noatime" ];
  services.fstrim.enable = true;

  # Low-latency RAM compression (lz4) + OOM protection
  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 50;
  };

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
  };

  # System, log, and Nix Store cleanup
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
    };
    optimise.automatic = true;
  };

  system.stateVersion = "26.05";
}
