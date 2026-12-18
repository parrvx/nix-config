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
    };

    allowRegistration = false;
  };

  users.groups.certs.members = [
    "prosody"
    "nginx"
  ];

  security.acme = {
    acceptTerms = true;
    defaults.email = "parrvx@proton.me";
    certs.${domain} = {
      group = "certs";
      webroot = "/var/lib/acme/acme-challenge";
      postRun = "systemctl reload prosody.service";
      extraDomainNames = [
        mucDomain
        uploadDomain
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

  networking.firewall.allowedTCPPorts = [
    80
    443
    5222
    5269
    5281
  ];
}
