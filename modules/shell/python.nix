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
      typst
      pyright # Loaded on demand only in this environment
      (python3.withPackages (
        ps: with ps; [
          polars
          duckdb
        ]
      ))
    ]);

  shellHook = ''
    ${old.shellHook}
    echo "-> Python, Pyright & Typst add-on active!"
  '';
})
