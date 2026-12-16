{ theme, ... }:
{
  services.mako = {
    enable = true;

    settings = {
      default-timeout = 5000;
      border-radius = 7;
      border-size = 2;
      padding = "15";
      margin = "20";
      border-color = theme.cyan;
      text-color = theme.fg;
      background-color = theme.bg;
      anchor = "top-right";
      font = "JetBrainsMono Nerd Font 11";

      "urgency=high" = {
        border-color = theme.red;
        text-color = theme.red;
      };
    };
  };
}
