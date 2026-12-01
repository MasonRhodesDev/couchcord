{
  description = "Controller-driven Discord voice control and activity overlay for gamescope game mode";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      cargoToml = builtins.fromTOML (builtins.readFile ./Cargo.toml);
      couchcord =
        {
          lib,
          rustPlatform,
        }:
        rustPlatform.buildRustPackage {
          pname = "couchcord";
          inherit (cargoToml.workspace.package) version;

          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./Cargo.toml
              ./Cargo.lock
              ./crates
              ./dist
              ./config.toml.example
              ./README.md
              ./LICENSE
              ./docs/SETUP.md
            ];
          };

          cargoLock.lockFile = ./Cargo.lock;

          postInstall = ''
            install -Dm644 dist/couchcordd.service $out/lib/systemd/user/couchcordd.service
            substituteInPlace $out/lib/systemd/user/couchcordd.service \
              --replace-fail /usr/bin/couchcordd $out/bin/couchcordd
            install -Dm644 config.toml.example $out/share/doc/couchcord/config.toml.example
            install -Dm644 README.md $out/share/doc/couchcord/README.md
            install -Dm644 docs/SETUP.md $out/share/doc/couchcord/SETUP.md
            install -Dm644 LICENSE $out/share/licenses/couchcord/LICENSE
          '';

          meta = {
            description = "Controller-driven Discord voice control and activity overlay for gamescope game mode";
            homepage = "https://github.com/MasonRhodesDev/couchcord";
            license = lib.licenses.mit;
            mainProgram = "couchcordd";
            platforms = lib.platforms.linux;
          };
        };
    in
    {
      overlays.default = final: _prev: {
        couchcord = final.callPackage couchcord { };
      };

      packages = forAllSystems (pkgs: {
        couchcord = pkgs.callPackage couchcord { };
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.couchcord;
      });

      checks = forAllSystems (pkgs: {
        couchcord = self.packages.${pkgs.stdenv.hostPlatform.system}.couchcord;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.couchcord ];
          packages = [
            pkgs.cargo-deny
            pkgs.clippy
            pkgs.rustfmt
            pkgs.rust-analyzer
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
