{
  description = "A Nix-flake-based C/C++ development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  outputs = {
    self,
    nixpkgs,
    treefmt-nix,
  }: let
    supportedSystems = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
    forEachSupportedSystem = f:
      nixpkgs.lib.genAttrs supportedSystems (
        system:
          f {
            pkgs = import nixpkgs {inherit system;};
          }
      );

    # treefmt configuration
    treefmtEval = forEachSupportedSystem (
      {pkgs}:
        treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs.clang-format.enable = true;
          programs.alejandra.enable = true;
          programs.statix.enable = true;
        }
    );
  in {
    # Formatter configuration
    formatter = forEachSupportedSystem ({pkgs}: treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);

    # Format checker
    checks = forEachSupportedSystem (
      {pkgs}: {
        formatting = treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      }
    );

    devShells = forEachSupportedSystem (
      {pkgs}: let
        llvmPkgs = pkgs.llvmPackages_latest;
      in {
        default = pkgs.mkShellNoCC {
          packages = [
            llvmPkgs.clang
            llvmPkgs.lld
            llvmPkgs.lldb
            llvmPkgs.libcxx
            llvmPkgs.llvm
            pkgs.clang-tools
            pkgs.cmake
            pkgs.ninja
          ];
        };
      }
    );
  };
}
