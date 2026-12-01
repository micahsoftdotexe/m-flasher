{
  description = "M-Flasher: back up, restore and install firmware on the M-VAVE FM-1 and SMK-37";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        m-flasher = pkgs.callPackage ./nix/package.nix { };
        m-flasher-usb = pkgs.callPackage ./nix/package.nix { withUsb = true; };
        default = m-flasher;
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = nixpkgs.lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      });

      overlays.default = final: _prev: {
        m-flasher = final.callPackage ./nix/package.nix { };
      };

      nixosModules.default = import ./nix/module.nix self;

      devShells = forAllSystems (
        pkgs:
        let
          pkg = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [ pkg ];
            packages = with pkgs; [
              clippy
              rustfmt
              rust-analyzer
              nodejs_22
            ];
            # for `cargo run`: the libraries the window loads at runtime
            LD_LIBRARY_PATH = nixpkgs.lib.makeLibraryPath pkg.runtimeLibs;
          };
        }
      );

      checks = forAllSystems (pkgs: {
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        module = pkgs.testers.runNixOSTest {
          name = "m-flasher-module";
          nodes.machine = {
            imports = [ self.nixosModules.default ];
            programs.m-flasher.enable = true;
          };
          testScript = ''
            machine.wait_for_unit("multi-user.target")
            machine.succeed("test -e /etc/udev/rules.d/70-m-flasher.rules")
            machine.succeed("lsmod | grep -w sg")
            machine.succeed("m-flasher --version | grep -F ${self.packages.${pkgs.stdenv.hostPlatform.system}.default.version}")
          '';
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-rfc-style);
    };
}
