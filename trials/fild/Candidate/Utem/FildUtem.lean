import Fsoa.Fild.Source
import Fsoa.Fild.GuestPreparation
import Reference.Projector

/-! Intermediate specialization only. The original FSOA submission is unchanged.
The input memory remains symbolic; no chosen initial host representative is baked in.
-/
namespace Fsoa.Fild.Utem
open Ayxg.QfAbv Ayxg.LTS.QfAbv Futamura.Reference
set_option maxRecDepth 10000
variable [FPInterpretation]

/-- Source control is represented by the existing host RIP field. -/
def label (edge : SourceData.Edge) : SymbolicLabel SourceData.Host where
  guard := .boolAnd (.eqBv 64 (.var (slot[17])) (.bvLit 64 edge.pc)) edge.label.guard
  update := edge.label.update

def system : Futamura.Sketch.System SourceData.Host SourceData.Edge where
  edgeSemantics := {
    source := fun _ => ()
    symbolicLabel := label
    nextControl := fun _ _ => () }
  transAt := fun _ => Ayxg.Enumeration.ofList SourceData.edges

abbrev Remaining : Ctx := [⟨"operand", .bv 64⟩, ⟨"memory", .array 64 8⟩]

/-- Typed ABI initializer, retaining an arbitrary operand and complete memory. -/
def entry : StateUpdate Remaining SourceData.Host :=
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 stackTop) (
  .cons (.bvLit 64 0) (
  .cons (.var .here) (
  .cons (.bvLit 64 cpuBase) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 1) (
  .cons (.bvLit 64 0xc388c0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 32 0) (
  .cons (.bvLit 512 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 32 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 16 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 64 0) (
  .cons (.bvLit 1 0) (
  .cons (.bvLit 1 0) (
  .cons (.bvLit 1 0) (
  .cons (.bvLit 1 0) (
  .cons (.bvLit 1 0) (
  .cons (.bvLit 1 0) (
  .cons (.var (.there .here)) (
  .nil)))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

theorem entry_exact (operand : Input) (memory : Mem 64 8) :
    entry.eval (.cons operand (.cons memory .nil)) =
      (sourceEntryWithMemory operand memory).env := by rfl

/-- Track scalar ABI fields; arrays remain symbolic except for explicitly
listed fixed-address bytes in the prepared profile. Unknown values, including
the input operand, never become facts merely because their cells are tracked. -/
def scalarCells : (ctx : Ctx) → Tracked ctx
  | [] => []
  | d :: rest =>
      let tail := (scalarCells rest).map fun cell => ⟨cell.1, cell.2.weaken d⟩
      match d.sort with
      | .array _ _ => tail
      | _ => ⟨d.sort, .variable .here⟩ :: tail

def tracked : Tracked SourceData.Host := scalarCells SourceData.Host

def residual (budget : Nat) :=
  Futamura.Reference.project budget tracked (fun (_ : Unit) => entry) () system

/-- Preserve the supplied observation, including full guest RAM, by erasing only
UTEM's context tag before invoking the existing mapping. -/
def observations (ram : GuestPreparation.RAM) :
    Futamura.Sketch.Observations SourceData.Host SourceData.Edge
      (Env GuestState.Target) (Env GuestState.Target) where
  effect := fun _ _ after => some (GuestState.observe ram ⟨0, after.env⟩)
  result := fun _ => none

theorem residual_correct (budget : Nat) (ram : GuestPreparation.RAM) :
    ∃ R, Futamura.Sketch.ProjectionCorrect
      (specification budget (fun (_ : Unit) => entry)
        (fun _ => .boolLit true) (observations ram))
      () system (residual budget) R :=
  project_correct budget tracked (fun (_ : Unit) => entry)
    (fun _ => .boolLit true) (observations ram) () system

/-- The residual observation is exactly the supplied mapping after tag erasure.
This proves mapping compatibility, not state erasure or guest well-formedness. -/
theorem mapping_unchanged (budget : Nat) (ram : GuestPreparation.RAM)
    (table : ContextTable SourceData.Host budget)
    (source : Config Unit SourceData.Host)
    (residual : Config Unit (ResidualCtx budget SourceData.Host))
    (related : StateRel table source residual) (target : Env GuestState.Target) :
    GuestState.Relates ram ⟨0, source.env⟩ target ↔
      GuestState.Relates ram ⟨0, eraseEnv residual.env⟩ target := by
  have same : eraseEnv residual.env = source.env := congrArg Config.env related.erase
  rw [same]

end Fsoa.Fild.Utem
