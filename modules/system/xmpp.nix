{
  config,
  pkgs,
  lib,
  ...
}:
let
  domain = "xmpp.parrvx.com";
  mucDomain = "conference.${domain}";
  uploadDomain = "upload.${domain}";
  turnDomain = "turn.${domain}";

  # Shared secret path outside the Nix Store for Prosody and Coturn.
  # Generate before enabling this module:
  # sudo install -d -m 0750 -o root -g certs /var/lib/prosody-secrets
  # openssl rand -hex 32 | sudo tee /var/lib/prosody-secrets/turn-secret > /dev/null
  # sudo chown root:certs /var/lib/prosody-secrets/turn-secret && sudo chmod 0640 /var/lib/prosody-secrets/turn-secret
  turnSecretFile = "/var/lib/prosody-secrets/turn-secret";
in
{
  services.prosody = {
    enable = true;
    admins = [ "admin@${domain}" ];

    ssl = {
      cert = "/var/lib/acme/${domain}/fullchain.pem";
      key = "/var/lib/acme/${domain}/key.pem";
    };

    httpFileShare = {
      domain = uploadDomain;
      size_limit = 100 * 1024 * 1024;
    };

    muc = [
      {
        domain = mucDomain;
        name = "Chat Rooms";
        restrictRoomCreation = false;
      }
    ];

    virtualHosts.${domain} = {
      enabled = true;
      domain = domain;
      ssl = {
        cert = "/var/lib/acme/${domain}/fullchain.pem";
        key = "/var/lib/acme/${domain}/key.pem";
      };
    };

    modules = {
      roster = true;
      saslauth = true;
      tls = true;
      dialback = true;
      disco = true;
      carbons = true;
      pep = true;
      mam = true;
      ping = true;
      admin_adhoc = true;
      http_files = true;
      cloud_notify = true; # Push notifications for mobile clients (Conversations)
      turn_external = true; # Advertises STUN/TURN server for audio/video calls
    };

    extraConfig = ''
      -- Message archiving and retention policy
      default_archive_policy = true
      archive_expires_after = "30d"

      -- Coturn integration (reads secret from disk outside the Nix Store)
      turn_external_host = "${turnDomain}"
      turn_external_port = 3478
      turn_external_secret = assert(io.open("${turnSecretFile}", "r")):read("*l")
    '';

    allowRegistration = false;
  };

  # STUN/TURN server for NAT traversal during audio/video calls (Dino <-> Conversations)
  services.coturn = {
    enable = true;
    use-auth-secret = true;
    static-auth-secret-file = turnSecretFile;
    realm = turnDomain;
    cert = "/var/lib/acme/${domain}/fullchain.pem";
    pkey = "/var/lib/acme/${domain}/key.pem";
    no-cli = true;
    no-tcp-relay = true;
    min-port = 49152;
    max-port = 65535;
  };

  # Grant shared read access to ACME certificates and the TURN secret file
  users.groups.certs.members = [
    "prosody"
    "nginx"
    "turnserver"
  ];

  security.acme = {
    acceptTerms = true;
    defaults.email = "parrvx@proton.me";
    certs.${domain} = {
      group = "certs";
      webroot = "/var/lib/acme/acme-challenge";
      postRun = "systemctl reload prosody.service coturn.service";
      extraDomainNames = [
        mucDomain
        uploadDomain
        turnDomain
      ];
    };
  };

  services.nginx = {
    enable = true;
    virtualHosts.${domain} = {
      locations."/.well-known/acme-challenge".root = "/var/lib/acme/acme-challenge";
      locations."/".return = "404";
    };
  };

  networking.firewall = {
    allowedTCPPorts = [
      80 # ACME HTTP-01 challenge
      443 # ACME / HTTPS
      3478 # STUN/TURN
      5222 # XMPP Client-to-Server (c2s)
      5269 # XMPP Server-to-Server (s2s / federation)
      5281 # Prosody HTTPS (HTTP File Share / BOSH / WebSocket)
      5349 # TURNS (TURN over TLS)
    ];

    allowedUDPPorts = [
      3478 # STUN/TURN
      5349 # TURNS
    ];

    # UDP port range for WebRTC media relay (audio/video)
    allowedUDPPortRanges = [
      {
        from = 49152;
        to = 65535;
      }
    ];
  };
}
