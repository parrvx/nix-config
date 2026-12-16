{
  pkgs,
  theme ? import ../theme.nix,
}:
let
  baseShell = import ./default.nix { inherit pkgs theme; };
in
baseShell.overrideAttrs (old: {
  packages =
    (old.packages or [ ])
    ++ (with pkgs; [
      rustc
      cargo
      rust-analyzer
      clippy
      rustfmt
      rustlings
      cargo-watch
      pkg-config
      openssl
    ]);

  RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";

  shellHook = ''
    ${old.shellHook}
    echo "-> Rust add-on active! ($(rustc --version))"
  '';
})
