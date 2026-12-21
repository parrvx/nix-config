{ pkgs, theme }:
let
  shellEnv = pkgs.callPackage ./shell-env.nix { inherit theme; };
in
{
  inherit shellEnv;
  myhelix = pkgs.callPackage ./helix.nix { inherit theme; };
  mytmux = pkgs.callPackage ./tmux.nix { inherit shellEnv theme; };
  myvis = pkgs.callPackage ./vis.nix { inherit shellEnv theme; };
  myqutebrowser = pkgs.callPackage ./qutebrowser.nix { inherit theme; };
}
