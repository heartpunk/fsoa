import Lake
open Lake DSL
package fsoa
require ayxg from git "https://github.com/heartpunk/ayxg.git" @ "7ccb93217f972c4c59b5929ded85b0312d9e4d87"
require oqqo from git "https://github.com/heartpunk/oqqo.git" @ "f9018cce616790cb4fc36c3e7f76880cfb3b4c35"
require myvu from git "https://github.com/heartpunk/myvu.git" @ "2b1e0301c427e94eeab28f370aa19cfd45cbf51c"
@[default_target]
lean_lib Fsoa where
  globs := #[`Fsoa.*]

lean_lib Candidate where
  srcDir := "trials/fild"
  globs := #[`Candidate, `Candidate.*]

lean_exe fsoa_fild_compiler where
  root := `Fsoa.Fild.CompilerRun
