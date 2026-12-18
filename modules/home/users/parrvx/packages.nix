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
      iamb
      zathura
      anki
      weechat
      chromium
      libreoffice
      luakit
      firefox
    ]);
}
