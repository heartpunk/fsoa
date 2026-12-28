import Lean
import Init.System.IO
import Ayxg.QfAbv.ExecutableFP
import Fsoa.Fild.Binding
import Fsoa.Fild.CompilerTargets
set_option maxRecDepth 10000

namespace Fsoa.Fild.CompilerRun
open Ayxg.QfAbv Ayxg.LTS.QfAbv Fsoa.Compiler

local instance : FPInterpretation := FPInterpretation.executableChoice

private def variableIndex : {Γ : Ctx} → {sort : TermSort} → Var Γ sort → Nat
  | _, _, .here => 0
  | _, _, .there v => variableIndex v + 1

private def missingIndex : {Γ : Ctx} → Construction.MissingInput Γ → Option Nat
  | _, .variable v => some (variableIndex v)
  | _, .memoryRead _ _ => none
  | _, .letBody _ missing => missingIndex missing

private def missingSummary {Γ : Ctx} (missing : Construction.MissingInput Γ) : String :=
  match missingIndex missing with
  | some index => s!"source slot {index}"
  | none => "memory input"

private def requestSummary {p : Problem} (pending : PendingMapping p) : String :=
  match pending.request with
  | .guard _ missing => s!"guard mapping for {missingSummary missing}"
  | .output _ ⟨_, slot⟩ => s!"output mapping for target slot {variableIndex slot}"
  | .update _ ⟨_, slot⟩ missing =>
      s!"update mapping for target slot {variableIndex slot} from {missingSummary missing}"

/-- Invoke the compiler's first wave for one WRUH function using the shared
binary mapping. This intentionally reports the compiler's current frontier;
it does not claim completed whole-region minimization. -/
def firstWaveSummary (problem : Problem) (model : JsonModel.FunctionModel) : String :=
  let frontier := firstWave problem
  let status :=
    if !frontier.requests.isEmpty then "mapping request"
    else if !frontier.unfinished.isEmpty then "unfinished"
    else if !frontier.translated.isEmpty then "translated"
    else "no entry edge"
  let requests := String.intercalate "; " (frontier.requests.map requestSummary)
  s!"{model.functionId} entry={model.entry} region-pcs={model.regionPCs.length} " ++
    s!"exit-pcs={model.exitPCs.length} edges={model.edges.length} " ++
    s!"first-wave={status} translated={frontier.translated.length} " ++
    s!"mapping-requests={frontier.requests.length} unfinished={frontier.unfinished.length}" ++
    (if requests.isEmpty then "" else s!" [{requests}]")

/-- Construct one set of function problems over one shared FILD binary context. -/
private def summarizeModels (models : List JsonModel.FunctionModel) : List String := Id.run do
  let ram := GuestPreparation.exampleRAM
  let binary := CompilerTargets.binaryContext ram
  return models.map fun model =>
    firstWaveSummary (binary.problem (CompilerTargets.functionTarget ram model)) model

/-- Build one shared mapping context and invoke the compiler for every function
in a direct WRUH model or whole-binary bundle. -/
def runBinaryText (text : String) : Except String (List String) := do
  let models ← JsonModel.parseBinaryText Fsoa.Fild.returnPC text
  return summarizeModels models

def main (args : List String) : IO Unit := do
  match args with
  | [path] =>
      if ← System.FilePath.isDir path then
        let entries ← System.FilePath.readDir path
        let files := (entries.toList.filter (fun entry => entry.fileName.endsWith ".json"))
          |>.mergeSort (fun left right => left.fileName < right.fileName)
        if files.isEmpty then throw <| IO.userError "function-model directory contains no JSON files"
        let ram := GuestPreparation.exampleRAM
        let binary := CompilerTargets.binaryContext ram
        IO.println s!"invoked FSOA for {files.length} function model file(s)"
        for file in files do
          let input ← IO.FS.readFile file.path
          let model ← match JsonModel.parseFunctionText Fsoa.Fild.returnPC input with
            | .ok model => pure model
            | .error message => throw <| IO.userError s!"{file.fileName}: {message}"
          let problem := binary.problem (CompilerTargets.functionTarget ram model)
          IO.println (firstWaveSummary problem model)
      else
        let input ← IO.FS.readFile path
        match runBinaryText input with
        | .ok summaries =>
            IO.println s!"invoked FSOA for {summaries.length} function(s)"
            summaries.forM IO.println
        | .error message => throw <| IO.userError message
  | _ =>
      throw <| IO.userError "usage: lake exe fsoa_fild_compiler <wruh-fresh-bundle.json|function-model-directory>"

end Fsoa.Fild.CompilerRun

def main (args : List String) : IO Unit := Fsoa.Fild.CompilerRun.main args
