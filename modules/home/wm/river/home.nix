{ ... }:
{
  imports = [
    ./river.nix
    ./fuzzel.nix
    ./wlr.nix
    ./mako.nix
    ./foot.nix
  ];

  programs.bottom = {
    enable = true;
    settings = {
      flags = {
        battery = true;
        # Optional: updates every 1.5s instead of 1s to reduce monitor CPU usage
        rate = 1500;
      };
    };
  };
}
