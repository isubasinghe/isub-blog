{
  description = "Astro blog development shell and post generator";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      forEachSystem = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in {
      packages = forEachSystem (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          new-post = pkgs.writers.writeHaskellBin "new-post" { } ./scripts/new-post.hs;
        in {
          inherit new-post;
          default = new-post;
        });

      devShells = forEachSystem (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in {
          default = pkgs.mkShell {
            packages = [
              pkgs.nodejs
              pkgs.yarn
              pkgs.ghc
              self.packages.${system}.new-post
            ];
          };
        });
    };
}
