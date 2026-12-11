{
  description = "C++ development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        strictDeps = true;
        packages = with pkgs; [
          gcc
          cmake
          ninja
          clang-tools
          gdb
          pkg-config
        ];
        buildInputs = with pkgs; [
          # Project dependencies
        ];
      };
    };
}
