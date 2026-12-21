{ pkgs, ... }:
let
  wgAddress = "10.100.0.1";
  wgPort = 51820;
  wgPrivateKeyFile = "/var/lib/wireguard/private.key";
in
{
  environment.systemPackages = with pkgs; [
    wireguard-tools
  ];

  # Installs mosh-server and opens UDP 60000-61000 on the firewall
  programs.mosh.enable = true;

  # Hardened SSH bound strictly to the WireGuard interface IP
  services.openssh = {
    enable = true;
    openFirewall = false;
    listenAddresses = [
      {
        addr = wgAddress;
        port = 22;
      }
    ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "parrvx" ];
    };
  };

  # Allow SSH/Mosh traffic arriving inside the authenticated WireGuard tunnel
  networking.firewall = {
    allowedUDPPorts = [ wgPort ];
    trustedInterfaces = [ "wg0" ];
  };

  networking.wireguard.interfaces.wg0 = {
    ips = [ "${wgAddress}/24" ];
    listenPort = wgPort;
    privateKeyFile = wgPrivateKeyFile;

    peers = [
      # Android Phone (WireGuard APK + Nix-on-Droid)
      {
        publicKey = "m0DvXss6Bu4Yb7hUxG7icMj4LrzD80a9bCMTGR6GoUE=";
        allowedIPs = [ "10.100.0.2/32" ];
      }
    ];
  };
}
