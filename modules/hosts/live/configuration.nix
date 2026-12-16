{
  pkgs,
  lib,
  modulesPath,
  inputs,
  myPkgs,
  theme,
  ...
}:
let
  nixosInstall = pkgs.writeShellApplication {
    name = "nix-config-install";
    runtimeInputs = with pkgs; [
      parted
      e2fsprogs
      dosfstools
      util-linux
      git
      gnused
      gnugrep
    ];
    text = builtins.readFile ../../../assets/scripts/install.sh;
  };
in
{
  imports = [
    # Official NixOS Live ISO base
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
    # Integrates Home Manager directly into the ISO image
    inputs.home-manager.nixosModules.home-manager
    # Your system modules (River, Pipewire, Autologin, Networking, etc.)
    ../../system/extra.nix
  ];

  # Silence ZFS forceImportRoot evaluation warning inherited from installation-cd-minimal.nix
  boot.zfs.forceImportRoot = false;

  # Disables minimal installer documentation to save space
  documentation.enable = lib.mkForce false;

  # Adds the 'nixos-install' command to the Live USB PATH
  environment.systemPackages = [
    nixosInstall
  ];

  # User configuration and embedded Home Manager
  users.users.parrvx = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "input"
      "audio"
    ];
    initialPassword = "nixos"; # Default password for sudo
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs myPkgs theme; };
    users.parrvx = import ../../home/users/parrvx;
  };

  # Live ISO network settings
  networking = {
    hostName = "nixos-live";
    wireless.enable = lib.mkForce false; # Avoids conflict with NetworkManager
  };

  # Prevents local network discovery and automatic mounting of host disks
  services.avahi.enable = lib.mkForce false;
  services.udisks2.enable = lib.mkForce false;

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";

  # Includes proprietary firmware (Intel, Realtek, Broadcom, MediaTek) for Wi-Fi support on Live USB
  hardware = {
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true;
    };
  };

  # On Live USB, zram helps significantly since / runs in RAM (tmpfs)
  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 50;
  };

  # Copies your flake source code into the ISO at /home/parrvx/nix-config
  system.activationScripts.copyFlake = ''
    mkdir -p /home/parrvx/nix-config
    cp -rn ${inputs.self}/* /home/parrvx/nix-config/
    chown -R parrvx:users /home/parrvx/nix-config
    chmod -R u+w /home/parrvx/nix-config
  '';

  # Pre-loads devShells into the ISO Nix Store so they work offline
  system.extraDependencies = [
    inputs.self.devShells.x86_64-linux.default.inputDerivation
    inputs.self.devShells.x86_64-linux.pentest.inputDerivation
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  system.stateVersion = "26.05";
}
