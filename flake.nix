{
  description = "Prebuilt Janitor packages and Nix overlay";

  inputs = {
    # 26.05 is the final supported nixpkgs release for x86_64-darwin.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  }: let
    sources = builtins.fromJSON (builtins.readFile ./sources.json);
    supportedSystems = builtins.attrNames sources.platforms;
  in
    flake-utils.lib.eachSystem supportedSystems (
      system: let
        pkgs = import nixpkgs {inherit system;};
        janitor = pkgs.callPackage ./default.nix {inherit sources;};
        overlayPkgs = import nixpkgs {
          inherit system;
          overlays = [self.overlays.default];
        };
      in {
        packages = {
          inherit janitor;
          default = janitor;
        };

        checks = {
          package = janitor;
          overlay-package = overlayPkgs.janitor;
        };

        apps = {
          janitor = {
            type = "app";
            program = "${janitor}/bin/janitor";
          };
          default = self.apps.${system}.janitor;
        };

        formatter = pkgs.alejandra;

        devShells.default = pkgs.mkShellNoCC {
          packages = [janitor];
        };
      }
    )
    // {
      overlays.default = final: _prev: {
        janitor = final.callPackage ./default.nix {inherit sources;};
      };
    };
}
