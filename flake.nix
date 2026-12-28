{
  description = "FSOA FILD state mapping contracts";

  inputs.ayxg.url = "github:heartpunk/ayxg/324752afe80b05d7fd8854834725cf5ee360f173";
  inputs.nixpkgs.follows = "ayxg/nixpkgs";
  inputs.lean4-nix.follows = "ayxg/ifrl/lean4-nix";
  inputs.floatlib-src.follows = "ayxg/floatlib-src";

  outputs = { ayxg, nixpkgs, lean4-nix, floatlib-src, ... }:
    let
      shellFor = system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ (lean4-nix.readToolchainFile ./lean-toolchain) ];
          };
          floatlib = pkgs.applyPatches {
            name = "floatlib-ayxg-scoped";
            src = floatlib-src;
            patches = [
              (ayxg.outPath + "/nix/floatlib-smt-rna.patch")
              (ayxg.outPath + "/nix/floatlib-axiom-footprint.patch")
            ];
          };
        in pkgs.mkShell {
          packages = [ pkgs.lean pkgs.git pkgs.z3 pkgs.curl ];
          AYXG_FLOATLIB_SOURCE = "${floatlib}";
          AYXG_FLOATLIB_SOURCE_KEY = "7553d244c7a4e02ffbbdc21eb66b70b9f37bb5e39e6f36a2dedb7834e1f830af";
        };
    in {
      devShells.x86_64-linux.default = shellFor "x86_64-linux";
      devShells.aarch64-darwin.default = shellFor "aarch64-darwin";
    };
}
