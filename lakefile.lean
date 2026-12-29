import Lake
open Lake DSL
package fsoa
require ayxg from git "https://github.com/heartpunk/ayxg.git" @ "c03dd2131f33d550095a13de626ec5b3369d9efa"
@[default_target]
lean_lib Fsoa where
  globs := #[`Fsoa.*]

lean_lib Candidate where
  srcDir := "trials/fild"
  globs := #[`Candidate, `Candidate.*]

lean_exe fsoa_fild_compiler where
  root := `Fsoa.Fild.CompilerRun
