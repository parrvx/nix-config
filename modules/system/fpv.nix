{ pkgs, ... }:
{
  specialisation.fpv.configuration = {
    system.nixos.tags = [ "fpv" ];

    programs.steam.enable = true;

    environment.systemPackages = with pkgs; [
      espeak-ng # Voice narration inside the simulator
      unzip
    ];

    hardware.uinput.enable = true;
    services.udev.packages = [ pkgs.game-devices-udev-rules ];
  };
}
