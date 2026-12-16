rec {
  # Core surfaces (OLED black base)
  bg = "#000000";
  bgAlt = "#101018";
  bgSel = "#1e1e2e";
  fg = "#f2f2f7";
  fgMuted = "#626278";

  # DedSec (Watch Dogs 2) neon accents
  cyan = "#00f0ff";
  magenta = "#ff007f";
  yellow = "#ffe600";
  mint = "#00ff9c";
  violet = "#b967ff";
  red = "#ff2a55";

  # Semantic roles
  accent = cyan;
  accentAlt = magenta;
  success = mint;
  warning = yellow;
  error = red;

  # Strip leading '#' for tools expecting raw hex (River, Foot, Fuzzel)
  strip = builtins.replaceStrings [ "#" ] [ "" ];
}
