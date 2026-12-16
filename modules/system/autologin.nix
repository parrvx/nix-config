{ lib, pkgs, ... }:
{
  services.getty.autologinUser = lib.mkForce "parrvx";

  programs.bash.loginShellInit = ''
    if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      exec river
    fi
  '';
}
