{ theme, ... }:
{
  programs.foot = {
    enable = true;
    server.enable = true; # Starts 'foot --server' via systemd --user

    settings = {
      main = {
        term = "xterm-256color";
        font = "JetBrainsMono Nerd Font:size=11";
      };

      colors-dark = {
        background = theme.strip theme.bg;
        foreground = theme.strip theme.fg;

        # ANSI palette aligned with Helix DedSec theme
        regular0 = theme.strip theme.bgAlt;
        regular1 = theme.strip theme.red;
        regular2 = theme.strip theme.mint;
        regular3 = theme.strip theme.yellow;
        regular4 = theme.strip theme.cyan;
        regular5 = theme.strip theme.magenta;
        regular6 = theme.strip theme.violet;
        regular7 = theme.strip theme.fg;

        bright0 = theme.strip theme.fgMuted;
        bright1 = "ff5c7c";
        bright2 = "5cffbe";
        bright3 = "fff05c";
        bright4 = "5cf5ff";
        bright5 = "ff5cad";
        bright6 = "d29eff";
        bright7 = "ffffff";
      };
    };
  };
}
