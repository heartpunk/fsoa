import Fsoa.Fild.CompilerRun

open Ayxg.QfAbv Fsoa.Compiler Fsoa.Fild.CompilerRun

local instance : FPInterpretation := FPInterpretation.executableChoice

private def variableIndex : {Γ : Ctx} → {sort : TermSort} → Var Γ sort → Nat
  | _, _, .here => 0
  | _, _, .there v => variableIndex v + 1

#eval let frontier := firstWave (fullProblem 0)
  let request := frontier.requests.head?.map fun pending => match pending.request with
    | .guard _ _ => "guard"
    | .output _ ⟨_, slot⟩ => s!"output {variableIndex slot}"
    | .update _ ⟨_, slot⟩ (.memoryRead _ _) => s!"memory access for output {variableIndex slot}"
    | .update _ ⟨_, slot⟩ _ => s!"update input for output {variableIndex slot}"
  (frontier.translated.length, frontier.requests.length, frontier.unfinished.length,
    frontier.work.ready.length, frontier.work.remaining.size, frontier.work.pendingComparison.length,
    frontier.work.deferred.length, frontier.stalled.length, request)
