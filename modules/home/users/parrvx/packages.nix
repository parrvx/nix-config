{
  pkgs,
  lib,
  myPkgs,
  ...
}:
{
  home.packages =
    (lib.filter lib.isDerivation (builtins.attrValues myPkgs))
    ++ (with pkgs; [
      zathura
      anki
      discord
      weechat
      chromium
      dino
    ]);
}
