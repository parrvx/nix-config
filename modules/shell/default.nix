{
  pkgs,
  theme ? import ../theme.nix,
}:
let
  shellEnv = pkgs.callPackage ../packages/shell-env.nix { inherit theme; };
in
pkgs.mkShell {
  packages =
    shellEnv.packages
    ++ (with pkgs; [
      nixfmt
      curl
      zk
    ]);

  shellHook = ''
    source ${shellEnv.initScript}
    echo "Nix development environment loaded!"
  '';
}
