{ pkgs, lib, ... }:
{
  programs.river-classic = {
    enable = true;
  };

  fonts = {
    enableDefaultPackages = false;
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      dejavu_fonts
      noto-fonts
      noto-fonts-color-emoji
    ];

    fontconfig = {
      enable = lib.mkForce true; # Overrides 'false' from installation-cd-minimal.nix
      defaultFonts = {
        monospace = [
          "JetBrainsMono Nerd Font"
          "DejaVu Sans Mono"
        ];
        sansSerif = [
          "Noto Sans"
          "DejaVu Sans"
        ];
        serif = [
          "Noto Serif"
          "DejaVu Serif"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };

  environment.systemPackages = with pkgs; [
    pulsemixer
    brightnessctl
    playerctl
    grim
    slurp
    imv
    wl-clipboard-rs
    swaybg
    fontconfig
  ];
}
