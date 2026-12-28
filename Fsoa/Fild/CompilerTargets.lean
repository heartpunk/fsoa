import Fsoa.Fild.CompilerProblem
import Fsoa.Fild.JsonModel

namespace Fsoa.Fild.CompilerTargets
open Ayxg.QfAbv Ayxg.LTS.QfAbv Fsoa.Compiler Fsoa.Fild

variable [FPInterpretation]

private def atPCs (pcs : List Nat) : Region Unit SourceData.Host :=
  ⟨fun _ => pcs.foldr (fun pc rest =>
    .boolOr (.eqBv 64 (CompilerControl.view .here) (.bvLit 64 pc)) rest) (.boolLit false)⟩

private def atPC (pc : Nat) : Region Unit SourceData.Host :=
  ⟨fun _ => .eqBv 64 (CompilerControl.view .here) (.bvLit 64 pc)⟩

/-- The one compiler context for the FILD binary's shared state mapping. -/
def binaryContext (ram : GuestPreparation.RAM) : BinaryContext :=
  CompilerProblem.binaryContext ram

/-- Turn any WRUH function record into the same entry, exit, and source-region
selectors. The JSON model supplies the function's own PCs and edges. -/
def functionTarget (ram : GuestPreparation.RAM) (model : JsonModel.FunctionModel) :
    FunctionTarget (binaryContext ram) where
  region := atPCs model.regionPCs
  entry := atPC model.entry
  exit := atPCs model.exitPCs
  -- The replayed helper has a concrete ABI constructor; other function
  -- records keep their independently supplied binary entry domain.
  entryOrigin :=
    if model.entry == (sourceEntryWithMemory 0 (Mem.ofFn fun _ => 0)).control then
      initializerImage (Γ := SourceData.Host)
        (fun (args : Input × Mem 64 8) => (sourceEntryWithMemory args.1 args.2).env)
        (fun args => GuestPreparation.Prepared ram args.2)
    else fun _ => True
  entryCovered := fun s _ binaryDomain _ =>
    CompilerProblem.binaryEntryCovered ram s binaryDomain
  indexedEdges := CompilerControl.indexedEdges model.edges

/-- Construct every function problem from one binary context and the same
mapping. The JSON models contribute only their regions and edges. -/
def problems (ram : GuestPreparation.RAM) (models : List JsonModel.FunctionModel) :
    List Problem := Id.run do
  let binary := binaryContext ram
  return models.map fun model => binary.problem (functionTarget ram model)

end Fsoa.Fild.CompilerTargets
