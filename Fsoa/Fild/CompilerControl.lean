import Fsoa.Slot
import Fsoa.Fild.SourceHost
import Fsoa.Compiler

namespace Fsoa.Fild.CompilerControl
open Ayxg.QfAbv Ayxg.LTS.QfAbv

/-- Host instruction pointer used to identify source control locations. -/
abbrev Context : Ctx := [⟨"pc", .bv 64⟩]

def view : SymbolicView SourceData.Host Context := fun v => by
  cases v with
  | here => exact .var (slot[17])
  | there v => nomatch v

theorem view_pc [FPInterpretation] (source : Env SourceData.Host) :
    Env.lookup (Subst.eval view source) .here = Env.lookup source (slot[17]) := by
  simp [Subst.eval_lookup, view, Eval.eval]

/-- Move the extracted edge's concrete source control into its guard. The
simultaneous update stays exactly the one extracted from the source. -/
def unitEdge (edge : SourceData.Edge) : SymbolicTransition Unit SourceData.Host :=
  ⟨(), some (),
    ⟨.boolAnd (.eqBv 64 (view .here) (.bvLit 64 edge.pc)) edge.label.guard,
      edge.label.update⟩⟩

theorem unitEdge_update (edge : SourceData.Edge) :
    (unitEdge edge).label.update = edge.label.update := rfl

theorem unitEdge_guard [FPInterpretation] (edge : SourceData.Edge)
    (source : Env SourceData.Host) :
    Eval.evalBool source (unitEdge edge).label.guard = true ↔
      Env.lookup source (slot[17]) = BitVec.ofNat 64 edge.pc ∧
        Eval.evalBool source edge.label.guard = true := by
  simp [unitEdge, view, Eval.evalBool, Eval.eval]

theorem unitEdge_nextPC [FPInterpretation] (edge : SourceData.Edge)
    (source : Env SourceData.Host)
    (same : edge.nextPC = edge.label.update.toSubst (slot[17])) :
    Eval.eval source edge.nextPC =
      Env.lookup ((unitEdge edge).label.update.eval source) (slot[17]) := by
  rw [unitEdge_update, StateUpdate.lookup_eval_eq_eval_toSubst, same]

private def site (pc : Nat) : SymbolicView SourceData.Host Context := fun v => by
  cases v with
  | here => exact .bvLit 64 pc
  | there v => nomatch v

/-- Keep the extracted source PC as compiler indexing information. -/
def indexedEdge [FPInterpretation] (edge : SourceData.Edge) :
    Fsoa.Compiler.IndexedEdge SourceData.Host Context view where
  edge := unitEdge edge
  sourceControl := site edge.pc
  sourceControl_correct := by
    intro source enabled
    have pc := (unitEdge_guard edge source).mp enabled
    apply SymbolicView.env_ext
    intro sort v
    cases v with
    | here => simp [site, view, Subst.eval_lookup, Eval.eval, pc.1]
    | there v => nomatch v

/-- Add source-control indexing to one model's extracted edges. -/
def indexedEdges [FPInterpretation] (edges : List SourceData.Edge) :
    List (Fsoa.Compiler.IndexedEdge SourceData.Host Context view) :=
  edges.map indexedEdge

end Fsoa.Fild.CompilerControl
