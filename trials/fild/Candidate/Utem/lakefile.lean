import Lake
open Lake DSL
package fildUtem
-- A direct dependency avoids inherited, checkout-relative FloatLib paths.
require floatlib from (run_io do
  let some source ← IO.getEnv "AYXG_FLOATLIB_SOURCE"
    | throw <| IO.userError "Run in the FSOA Nix development shell"
  let some key ← IO.getEnv "AYXG_FLOATLIB_SOURCE_KEY"
    | throw <| IO.userError "Missing patched FloatLib source identity"
  let writable := __dir__ / ".lake" / ("floatlib-source-" ++ key)
  unless ← writable.pathExists do
    IO.FS.createDirAll writable
    let result ← IO.Process.output { cmd := "cp", args := #["-R", source ++ "/.", writable.toString] }
    if result.exitCode != 0 then throw <| IO.userError result.stderr
    let result ← IO.Process.output { cmd := "chmod", args := #["-R", "u+w", writable.toString] }
    if result.exitCode != 0 then throw <| IO.userError result.stderr
  return System.FilePath.mk ".lake" / ("floatlib-source-" ++ key))
require ayxg from git "https://github.com/heartpunk/ayxg.git" @ "7f93f63bc1975988c4009808134c2f3dd20d3313"
require fsoa from "../../../.."
require utemReborn from git "https://github.com/heartpunk/utem.git" @ "330bd77b22551827454c900862dab3b3501fb06a"
@[default_target]
lean_lib FildUtem where
  roots := #[`FildUtem, `SourceBridge, `Prepared]
