import Lake
open Lake DSL
package fsoa
require ayxg from git "https://github.com/heartpunk/ayxg.git" @ "ba92bb3094390fce6b3d361d86d98f955d377463"
require oqqo from git "https://github.com/heartpunk/oqqo.git" @ "ad6be06a3e4da6b3a0572b1d384f206509dd5fde"
require myvu from git "https://github.com/heartpunk/myvu.git" @ "6145b82cd009a84730c90711bec9fe1c64acc86a"
@[default_target]
lean_lib Fsoa where
  globs := #[`Fsoa.*]

lean_lib Candidate where
  srcDir := "trials/fild"
  globs := #[`Candidate, `Candidate.*]

lean_exe fsoa_fild_compiler where
  root := `Fsoa.Fild.CompilerRun
