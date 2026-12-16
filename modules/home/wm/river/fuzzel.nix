{ theme, ... }:
{
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        width = 30;
        font = "JetBrainsMono Nerd Font:size=20";
        terminal = "footclient";
        layer = "overlay";
        horizontal-pad = 10;
        vertical-pad = 10;
        inner-pad = 10;
      };
      colors = {
        background = "${theme.strip theme.bg}ff";
        text = "${theme.strip theme.fg}ff";
        match = "${theme.strip theme.cyan}ff";
        selection = "${theme.strip theme.magenta}ff";
        selection-text = "${theme.strip theme.bg}ff";
        selection-match = "${theme.strip theme.yellow}ff";
        border = "${theme.strip theme.cyan}ff";
      };
      border = {
        width = 2;
        radius = 7;
      };
    };
  };
}
