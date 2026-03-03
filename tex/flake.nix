{
  description = "A Nix-flake-based LaTeX development environment";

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
          programs.typos = {
            enable = true;
            excludes = [
              "ACM-Reference-Format.bst"
              "acmart.cls"
              "*.bib"
              "*.bbl"
              "*.aux"
              "*.log"
              "*.out"
              "*.pdf"
            ];
          };
          programs.texfmt.enable = true;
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

    # App to build and open the PDF
    apps = forEachSupportedSystem (
      {pkgs}: {
        default = {
          type = "app";
          program = toString (pkgs.writeShellScript "build-pdf" ''
            set -e
            echo "Building PDF..."
            ${pkgs.texlive.combined.scheme-full}/bin/latexmk -pdf -interaction=nonstopmode main.tex
            echo "PDF built successfully: main.pdf"

            # Open the PDF if on macOS
            if [[ "$OSTYPE" == "darwin"* ]]; then
              open main.pdf
            elif command -v xdg-open &> /dev/null; then
              xdg-open main.pdf
            else
              echo "PDF ready at: $(pwd)/main.pdf"
            fi
          '');
        };

        # App to clean build artifacts
        clean = {
          type = "app";
          program = toString (pkgs.writeShellScript "clean-latex" ''
            set -e
            echo "Cleaning LaTeX build artifacts..."
            ${pkgs.texlive.combined.scheme-full}/bin/latexmk -c main.tex
            rm -f *.bbl *.run.xml *.synctex.gz
            echo "Clean complete!"
          '');
        };
      }
    );

    devShells = forEachSupportedSystem (
      {pkgs}: {
        default = pkgs.mkShellNoCC {
          packages = with pkgs; [
            texlive.combined.scheme-full
            texlab
          ];
        };
      }
    );
  };
}
