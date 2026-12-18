{ ... }:
{
  imports = [
    ../../wm/river/home.nix
    ../../../shell/bash.nix
    ./git.nix
    ./packages.nix
    ./passage.nix
  ];

  home = {
    username = "parrvx";
    homeDirectory = "/home/parrvx";
    stateVersion = "26.05";
  };

  # Set Qutebrowser as the default web browser for XDG MIME types
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
    };
  };
  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;
}
