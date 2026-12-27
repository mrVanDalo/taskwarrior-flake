{
  description = "taskwarrior packages and modules";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
    taskshell.url = "github:mrvandalo/taskshell"; # tasksh without hardcoded color codes
    taskshell.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{
      flake-parts,
      taskshell,
      self,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      top@{
        config,
        lib,
        inputs,
        ...
      }:
      {
        imports = [
          ./nix/formatter.nix
        ];
        systems = [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
          "x86_64-darwin"
        ];

        perSystem =
          {
            pkgs,
            system,
            self',
            ...
          }:
          {
            packages.taskwarrior = pkgs.taskwarrior3.overrideAttrs (old: {
              # Provide cxxbridge so corrosion does not run `cargo install
              # cxxbridge-cmd` during the build (fails against the vendored crates).
              nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ self'.packages.cxxbridge-cmd ];
            });
            packages.cxxbridge-cmd = pkgs.callPackage ./pkgs/cxxbridge-cmd { };
            packages.tasksh = (taskshell.packages.${system}.default).overrideAttrs (old: {
              cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DCMAKE_POLICY_VERSION_MINIMUM=3.5" ];
              postPatch = (old.postPatch or "") + ''
                # Fix CMake policy compatibility with CMake >= 4.0
                substituteInPlace test/CMakeLists.txt \
                  --replace-fail 'cmake_policy(SET CMP0037 OLD)' 'cmake_policy(SET CMP0037 NEW)'
              '';
            });
            packages.taskwarrior-hooks = pkgs.callPackage ./pkgs/taskwarrior-hooks { };
            packages.bugwarrior = pkgs.callPackage ./pkgs/bugwarrior {
              taskwarrior3 = self'.packages.taskwarrior;
              kanboard = pkgs.python3Packages.callPackage ./pkgs/kanboard { };
              phabricator = pkgs.python3Packages.callPackage ./pkgs/phabricator { };
            };
            packages.kanboard = pkgs.python3Packages.callPackage ./pkgs/kanboard { };
            packages.phabricator = pkgs.python3Packages.callPackage ./pkgs/phabricator { };

            checks = {

              # Test that overlay works by building a minimal NixOS config with it
              overlay-test =
                (inputs.nixpkgs.lib.nixosSystem {
                  inherit system;
                  modules = [
                    (
                      { pkgs, ... }:
                      {
                        nixpkgs.overlays = [ top.self.overlays.default ];
                        boot.loader.grub.enable = false;
                        fileSystems."/" = {
                          device = "none";
                          fsType = "tmpfs";
                        };
                        system.stateVersion = "25.11";

                        environment.systemPackages = with pkgs; [
                          #taskwarrior
                          tasksh
                          taskwarrior-hooks
                          bugwarrior
                          kanboard
                          phabricator
                        ];
                      }
                    )
                  ];
                }).config.system.build.toplevel;
            };

          };

        flake =
          { ... }:
          {

            overlays.default = final: prev: {
              taskwarrior = self.packages.${final.system}.taskwarrior;
              tasksh = self.packages.${final.system}.tasksh;
              taskwarrior-hooks = self.packages.${final.system}.taskwarrior-hooks;
              bugwarrior = self.packages.${final.system}.bugwarrior;
              kanboard = self.packages.${final.system}.kanboard;
              phabricator = self.packages.${final.system}.phabricator;
            };

            hmModules.bugwarrior = {
              imports = [ ./home-manager/bugwarrior ];
            };

          };
      }
    );
}
