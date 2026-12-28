module

public import Fsoa.EnvProduct
public import Fsoa.SymbolicRelation
public import Fsoa.Compiler.Construction
public import Fsoa.Compiler

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv
variable [FPInterpretation]

/-- A directly retained bit-vector slot is witnessed by an equality found in
an actual mapping constraint. Neither expression is a presumed result. -/
structure DirectSlot {spaces : StateSpaces} (m : StateMapping spaces)
    (source : Var spaces.source (.bv width)) (target : Var spaces.target (.bv width)) where
  witness : PLift (∀ env, m.constraint.Holds env →
    Eval.evalBool env (.eqBv width (.var (leftVar source))
      (.var (rightVar spaces.source target))) = true)
  found : Construction.findBindingConjunct
    (.eqBv width (.var (leftVar source)) (.var (rightVar spaces.source target)))
    m.constraint = some witness

theorem DirectSlot.sound {spaces : StateSpaces} {m : StateMapping spaces}
    {source : Var spaces.source (.bv width)} {target : Var spaces.target (.bv width)}
    (d : DirectSlot m source target) (s : Env spaces.source) (t : Env spaces.target)
    (related : m.Relates s t) : Env.lookup s source = Env.lookup t target := by
  have h := d.witness.down (pairEnv s t) related
  simpa [Eval.evalBool, Eval.eval, pair_lookup_left, SymbolicView.lookup_right] using h

/-- A direct mapped slot supplies an input read to AYXG's existing
    structural expression constructor. -/
def DirectSlot.checked {spaces : StateSpaces} {m : StateMapping spaces}
    {source : Var spaces.source (.bv width)} {target : Var spaces.target (.bv width)}
    (d : DirectSlot m source target) :
    Construction.CheckedExpr m.Relates (.var source) :=
  ⟨.var target, fun s t related => (d.sound s t related).symm⟩

/-- The direct-slot construction case accepts only reads justified by mapping
clauses. Other sorts and mapping forms remain for other construction cases. -/
structure DirectReads {spaces : StateSpaces} (m : StateMapping spaces) where
  read : {width : Nat} → (source : Var spaces.source (.bv width)) →
    Option (Σ target : Var spaces.target (.bv width), DirectSlot m source target)

def DirectReads.inputReads {spaces : StateSpaces} {m : StateMapping spaces}
    (direct : DirectReads m) : Construction.InputReads m.Relates where
  read := fun {sort} source =>
    match sort with
    | .bv _ => (direct.read source).map fun ⟨_, slot⟩ => slot.checked
    | .bool => none
    | .array _ _ => none
    | .fp _ => none
    | .roundingMode => none

/-- This certificate ties a translated RHS to the actual source update and
    its target destination. All assignments use the same pre-state. It is one
    construction case, not a definition of general representability. -/
structure DirectAssignment {spaces : StateSpaces} (m : StateMapping spaces)
    (reads : DirectReads m)
    (sourceUpdate : StateUpdate spaces.source spaces.source)
    (targetUpdate : StateUpdate spaces.target spaces.target)
    (source : Var spaces.source (.bv width)) (target : Var spaces.target (.bv width)) where
  slot : DirectSlot m source target
  rhs : Construction.Translated reads.inputReads (sourceUpdate.toSubst source)
  emitted : targetUpdate.toSubst target = rhs.result

theorem DirectAssignment.rhs_correct {spaces : StateSpaces} {m : StateMapping spaces}
    {reads : DirectReads m}
    {sourceUpdate : StateUpdate spaces.source spaces.source}
    {targetUpdate : StateUpdate spaces.target spaces.target}
    {source : Var spaces.source (.bv width)} {target : Var spaces.target (.bv width)}
    (d : DirectAssignment m reads sourceUpdate targetUpdate source target)
    (s : Env spaces.source) (t : Env spaces.target) (related : m.Relates s t) :
    Eval.eval t (targetUpdate.toSubst target) = Eval.eval s (sourceUpdate.toSubst source) := by
  rw [d.emitted]
  exact d.rhs.correct s t related

/-- One direct construction case: the emitted assignment is tied to an
actual source edge and the corresponding retained destination slot. This is
not a completeness claim and does not classify unsupported edges as rejected. -/
structure DirectEdgeAssignment (p : Problem)
    (reads : DirectReads p.mapping.val)
    (edge : Ayxg.LTS.QfAbv.SymbolicTransition Unit p.spaces.source)
    (emitted : SymbolicLabel p.spaces.target)
    (source : Var p.spaces.source (.bv width))
    (target : Var p.spaces.target (.bv width)) where
  member : edge ∈ p.sourceEdges
  assignment : DirectAssignment p.mapping.val reads edge.label.update emitted.update source target

theorem DirectEdgeAssignment.rhs_correct {p : Problem}
    {reads : DirectReads p.mapping.val}
    {edge : Ayxg.LTS.QfAbv.SymbolicTransition Unit p.spaces.source}
    {emitted : SymbolicLabel p.spaces.target}
    {source : Var p.spaces.source (.bv width)} {target : Var p.spaces.target (.bv width)}
    (d : DirectEdgeAssignment p reads edge emitted source target)
    (s : Env p.spaces.source) (t : Env p.spaces.target)
    (related : p.mapping.val.Relates s t) :
    Eval.eval t (emitted.update.toSubst target) =
      Eval.eval s (edge.label.update.toSubst source) :=
  d.assignment.rhs_correct s t related

/-- A translated guard originates in an actual source edge, including the
fixed region and first-exit bound. This certificate is a partial construction
case, not a caller-supplied edge selection or a complete compiler. -/
structure DirectEdgeGuard (p : Problem)
    (reads : DirectReads p.mapping.val)
    (edge : Ayxg.LTS.QfAbv.SymbolicTransition Unit p.spaces.source)
    (emitted : SymbolicLabel p.spaces.target) where
  member : edge ∈ p.sourceEdges
  guard : Construction.Translated reads.inputReads
    (.boolAnd ((p.region.diff p.exit).formulaAt ()) edge.label.guard)
  emittedGuard : emitted.guard = guard.result

theorem DirectEdgeGuard.guard_correct {p : Problem}
    {reads : DirectReads p.mapping.val}
    {edge : Ayxg.LTS.QfAbv.SymbolicTransition Unit p.spaces.source}
    {emitted : SymbolicLabel p.spaces.target}
    (d : DirectEdgeGuard p reads edge emitted)
    (s : Env p.spaces.source) (t : Env p.spaces.target)
    (related : p.mapping.val.Relates s t) :
    Eval.eval t emitted.guard =
      Eval.eval s (.boolAnd ((p.region.diff p.exit).formulaAt ()) edge.label.guard) := by
  rw [d.emittedGuard]
  exact d.guard.correct s t related

/-- This partial direct-edge case uses one source edge and one read environment
for its guard and every output. Contexts containing other sorts require their
own construction rules; they are not presumed to be unchanged. -/
structure DirectEdge (p : Problem) (reads : DirectReads p.mapping.val)
    (edge : Ayxg.LTS.QfAbv.SymbolicTransition Unit p.spaces.source)
    (emitted : SymbolicLabel p.spaces.target) where
  guard : DirectEdgeGuard p reads edge emitted
  assignments : ∀ (width : Nat) (target : Var p.spaces.target (.bv width)),
    ∃ source : Var p.spaces.source (.bv width),
      Nonempty (DirectEdgeAssignment p reads edge emitted source target)
  allTargetSlotsAreBv : ∀ {sort} (_target : Var p.spaces.target sort),
    ∃ width, sort = .bv width

/-- A composed-chunk assignment uses the actual AYXG composition of its
source edges. Visibility of skipped steps is a separate obligation. -/
abbrev ChunkAssignment (p : Problem) (reads : DirectReads p.mapping.val)
    (chunk : SourceChunk p) (emitted : SymbolicLabel p.spaces.target)
    (source : Var p.spaces.source (.bv width))
    (target : Var p.spaces.target (.bv width)) :=
  DirectAssignment p.mapping.val reads chunk.label.update emitted.update source target

structure ChunkGuard (p : Problem) (reads : DirectReads p.mapping.val)
    (chunk : SourceChunk p) (emitted : SymbolicLabel p.spaces.target) where
  guard : Construction.Translated reads.inputReads chunk.label.guard
  emittedGuard : emitted.guard = guard.result

end Fsoa.Compiler
