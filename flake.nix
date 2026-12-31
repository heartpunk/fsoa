{
  description = "FSOA FILD state mapping contracts";

  inputs.ayxg.url = "github:heartpunk/ayxg/ba92bb3094390fce6b3d361d86d98f955d377463";
  inputs.nixpkgs.follows = "ayxg/nixpkgs";
  inputs.lean4-nix.follows = "ayxg/ifrl/lean4-nix";

  outputs = { ayxg, nixpkgs, lean4-nix, ... }:
    let
      shellFor = system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ (lean4-nix.readToolchainFile ./lean-toolchain) ];
          };
        in pkgs.mkShell {
          packages = [ pkgs.lean pkgs.git pkgs.z3 pkgs.curl ];
        };
    in {
      devShells.x86_64-linux.default = shellFor "x86_64-linux";
      devShells.aarch64-darwin.default = shellFor "aarch64-darwin";
    };
}
