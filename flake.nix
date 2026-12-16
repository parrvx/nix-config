{
  description = "NixOS and Home Manager configuration";

  inputs = {
    # Uses the official GitHub branch for better flake.lock and binary cache support
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";

      # Single pkgs instance reused across all standard outputs
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      theme = import ./modules/theme.nix;
      myPkgs = import ./modules/packages { inherit pkgs theme; };
    in
    {
      formatter.${system} = pkgs.nixfmt-tree;

      packages.${system} = (pkgs.lib.filterAttrs (_: pkgs.lib.isDerivation) myPkgs) // {
        iso = self.nixosConfigurations.live.config.system.build.isoImage;
      };

      devShells.${system} = {
        default = import ./modules/shell { inherit pkgs theme; };
        python = import ./modules/shell/python.nix { inherit pkgs theme; };
        rust = import ./modules/shell/rust.nix { inherit pkgs theme; };
        pentest = import ./modules/shell/pentest.nix { inherit pkgs theme; };
      };

      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs myPkgs theme; };
          modules = [
            # Reuses the exact same 'pkgs' already evaluated above (avoids double evaluation)
            { nixpkgs.pkgs = pkgs; }
            ./modules/hosts/nixos
          ];
        };

        live = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs myPkgs theme; };
          modules = [
            # Allows unfree packages on the Live ISO without conflicting with installer overlays
            { nixpkgs.config.allowUnfree = true; }
            ./modules/hosts/live/configuration.nix
          ];
        };
      };

      homeConfigurations."parrvx@nixos" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs myPkgs theme; };
        modules = [
          ./modules/home/users/parrvx
        ];
      };
    };
}
