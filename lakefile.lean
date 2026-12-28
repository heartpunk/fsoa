import Lake
open Lake DSL
package fsoa
require ayxg from git "https://github.com/heartpunk/ayxg.git" @ "324752afe80b05d7fd8854834725cf5ee360f173"
@[default_target]
lean_lib Fsoa where
  globs := #[`Fsoa.*]

lean_lib Candidate where
  srcDir := "trials/fild"
  globs := #[`Candidate, `Candidate.*]

lean_exe fsoa_fild_compiler where
  root := `Fsoa.Fild.CompilerRun
