module

public import Fsoa.Compiler

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

abbrev MissingInput := Construction.MissingInput

/-- The expression boundary also requires the exact structural construction. -/
structure Factored (projection : Subst T S) (input : Expr S sort) where
  val : Expr T sort
  property : ∀ s, Eval.eval (Subst.eval projection s) val = Eval.eval s input
  built : (Construction.constructExpr (Construction.directReads projection) input).toOption.map
    (fun checked => checked.val) = some val

def recognizeExpr (projection : Subst T S) (input : Expr S sort) :
    Except (MissingInput S) (Factored projection input) :=
  match h : Construction.constructExpr (Construction.directReads projection) input with
  | .error issue => .error issue
  | .ok checked => .ok ⟨checked.val, (fun s => checked.property s _ rfl), by
      simp [h, Except.toOption]⟩

def factor (projection : Subst T S) (input : Expr S sort) :=
  (recognizeExpr projection input).toOption

/-- Compatibility for source-region analysis, using the same structural builder. -/
def factorUpdate (projection : Subst T S) (rhs : Subst O S) :
    Option { update : StateUpdate T O // ∀ s,
      update.eval (Subst.eval projection s) = Subst.eval rhs s } := do
  let update ← (Construction.constructUpdate (Construction.directReads projection) rhs).toOption
  return ⟨update.val, fun s => update.property s _ rfl⟩

theorem output_eval (p : Problem) (label : SymbolicLabel p.source) (s : Env p.source) :
    Subst.eval (Construction.outputExpressions p.projection label) s =
      Subst.eval p.projection (label.update.eval s) := by
  apply SymbolicView.env_ext
  intro sort v
  simp only [Construction.outputExpressions, Subst.eval_lookup, Expr.eval_subst,
    StateUpdate.eval_eq_subst_eval]

/-- Every constructed label is attached to its actual source occurrence.
The correspondence proof works in both directions and does not add admission assumptions. -/
theorem constructed_correct (p : Problem)
    (sequence : Construction.LabelSequence (Construction.Bound p.binding) p.projection (p.edges.map (fun e => e.label))) :
    Correct p sequence.outputs := by
  refine ⟨fun s t => observe p s = t, (fun _ _ => rfl), ?_⟩
  refine ⟨fun _ _ h => h, ?_, ?_⟩
  · intro s t s' related step
    rcases step with ⟨edge, member, denotes⟩
    have inLabels : edge.label ∈ sequence.pairs.map (fun pair => pair.1) := by
      rw [sequence.inputs]
      exact List.mem_map.mpr ⟨edge, member, rfl⟩
    obtain ⟨⟨label, checked⟩, inPairs, eq⟩ := List.mem_map.mp inLabels
    dsimp at eq
    subst label
    have sourceLabel : edge.label.denotes s.env s'.env :=
      SymbolicEdgeSemantics.denotes_symbolicLabel denotes
    have facts := checked.property s.env t ((p.binding_exact s.env t).2 related)
    have targetEdge : targetStep p sequence.outputs t (observe p s') := by
      refine ⟨checked.val, List.mem_map.mpr ⟨⟨edge.label, checked⟩, inPairs, rfl⟩,
        facts.1.trans sourceLabel.1, ?_⟩
      rw [facts.2, output_eval, sourceLabel.2]
      rfl
    refine ⟨observe p s', ?_, rfl⟩
    rw [related]
    exact step_weakMatch _ _ targetEdge
  · intro s t t' related targetEdge
    rcases targetEdge with ⟨label, member, enabled, updated⟩
    obtain ⟨⟨sourceLabel, checked⟩, inPairs, eq⟩ := List.mem_map.mp member
    dsimp at eq
    subst label
    have inLabels : sourceLabel ∈ p.edges.map (fun e => e.label) := by
      rw [← sequence.inputs]
      exact List.mem_map.mpr ⟨⟨sourceLabel, checked⟩, inPairs, rfl⟩
    obtain ⟨edge, edgeMember, eq⟩ := List.mem_map.mp inLabels
    subst sourceLabel
    have facts := checked.property s.env t ((p.binding_exact s.env t).2 related)
    let s' := SymbolicTransition.edgeSemantics.nextConfig edge s
    have sourceEdge : sourceStep p s s' :=
      ⟨edge, edgeMember, Subsingleton.elim _ _, facts.1.symm.trans enabled, rfl⟩
    have output : observe p s' = t' := by
      rw [← updated, facts.2, output_eval]
      rfl
    refine ⟨s', ?_, output⟩
    rw [← related, ← output]
    exact step_weakMatch _ _ sourceEdge

/-- The builder produces the whole program in a single traversal. The public
result binds that exact output to both construction and weak-bisimulation proofs. -/
def constructProgram (p : Problem) :
    Except (Construction.InputIssue p.source p.target) (BuiltProgram p) :=
  match h : Construction.constructLabels p.projection p.inputs (p.edges.map (fun e => e.label)) with
  | .error issue => .error issue
  | .ok sequence => .ok ⟨sequence.outputs, constructed_correct p sequence, by
      refine ⟨p.inputs, directChunks p, ?_⟩
      rw [directChunks_labels]
      simp [h, Except.toOption]⟩

end Fsoa.Compiler
