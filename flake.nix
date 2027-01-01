{
  description = "Lumine's NixOS config";

  # dependencies are pinned in .tack/pins.toml: `tack look` previews upstream
  # drift, `tack update` refreshes .tack/pins.lock.json, `tack undo` rolls back
  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; };
      inherit (inputs)
        nixpkgs
        home-manager
        agenix
        disko
        ;

      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      overlays.default = final: _: { lumine = import ./packages { pkgs = final; }; };

      mkHost =
        hostName:
        nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            secretsPath = ./secrets;
          };
          modules = [
            { nixpkgs.overlays = [ self.overlays.default ]; }
            ./hosts/${hostName}
            ./modules
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
            }
            agenix.nixosModules.default
            disko.nixosModules.disko
          ];
        };
    in
    {
      inherit overlays;
      nixosConfigurations = {
        luminix = mkHost "luminix";
        luminova = mkHost "luminova";
        luminadel = mkHost "luminadel";
        luminout = mkHost "luminout";
        luminode = mkHost "luminode";
        luminet = mkHost "luminet";
      };

      packages.${system} = import ./packages { inherit pkgs; };

      formatter.${system} = pkgs.nixfmt-tree;

      devShells.${system}.lint = pkgs.mkShell {
        packages = [
          inputs.nib.packages.${system}.default
          pkgs.deadnix
        ];
      };
    };
}
