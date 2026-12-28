module

public import Fsoa.Compiler.Compilation

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv
variable [FPInterpretation]

/-- Proof-only closure from every environment in the supplied source entry region, including
backedges. This is not a supplied precondition, state enumerator, bounded
unfolding, or required compiler phase. -/
inductive ReachableFromEntry (p : Problem) : SourceState p → Prop where
  | entry (env : Env p.source) (atEntry : p.AtEntry ⟨(), env⟩) :
      ReachableFromEntry p ⟨(), env⟩
  | step : ReachableFromEntry p s → sourceStep p s s' → ReachableFromEntry p s'

def CanonicalRelation (p : Problem) (s : SourceState p) (t : Env p.target) : Prop :=
  ReachableFromEntry p s ∧ observe p s = t

private theorem reachable_silent (reachable : ReachableFromEntry p s)
    (path : SilentStar (Silent (sourceStep p) (observe p)) s s') :
    ReachableFromEntry p s' := by
  induction path with
  | refl => exact reachable
  | cons edge tail ih => exact ih (.step reachable edge.1)

theorem reachable_match (reachable : ReachableFromEntry p s)
    (matched : WeakMatch (sourceStep p) (observe p) before after s s') :
    ReachableFromEntry p s' := by
  rcases matched.2.2 with silent | visible
  · exact reachable_silent reachable silent.2
  · rcases visible with ⟨_, a, b, beforePath, edge, _, _, suffix⟩
    exact reachable_silent (.step (reachable_silent reachable beforePath) edge) suffix

/-- Every correctness witness already contains the canonical relation on
reachable states: source closure and agreement force its target value. -/
private theorem witness_covers_reachable
    {p : Problem} {program : Program p} {R : SourceState p → Env p.target → Prop}
    {s : SourceState p}
    (initial : ∀ env, p.AtEntry ⟨(), env⟩ →
      R ⟨(), env⟩ (observe p ⟨(), env⟩))
    (bisim : WeakBisimulation (sourceStep p) (targetStep p program) (observe p) R)
    (reachable : ReachableFromEntry p s) : R s (observe p s) := by
  induction reachable with
  | entry env atEntry => exact initial env atEntry
  | step reachable edge ih =>
    obtain ⟨t', _, related⟩ := bisim.sourceForth _ _ _ ih edge
    have agrees := bisim.agrees _ _ related
    simpa only [← agrees] using related

/-- No target program is lost by fixing the relation, even with source cycles. -/
theorem correct_iff_canonical (p : Problem) (program : Program p) :
    Correct p program ↔
      WeakBisimulation (sourceStep p) (targetStep p program) (observe p) (CanonicalRelation p) := by
  constructor
  · rintro ⟨R, initial, bisim⟩
    have covered : ∀ s t, CanonicalRelation p s t → R s t := by
      intro s t related
      rw [← related.2]
      exact witness_covers_reachable initial bisim related.1
    constructor
    · intro s t related
      exact related.2
    · intro s t s' related edge
      obtain ⟨t', matched, next⟩ := bisim.sourceForth s t s' (covered s t related) edge
      exact ⟨t', matched, .step related.1 edge, bisim.agrees _ _ next⟩
    · intro s t t' related edge
      obtain ⟨s', matched, next⟩ := bisim.targetBack s t t' (covered s t related) edge
      exact ⟨s', matched, reachable_match related.1 matched, bisim.agrees _ _ next⟩
  · intro bisim
    exact ⟨CanonicalRelation p, fun env atEntry => ⟨.entry env atEntry, rfl⟩, bisim⟩

/-- Only the two transition-matching obligations remain. Initial coverage and
agreement follow from the now-fixed relation, rather than new assumptions. -/
abbrev CanonicalConditions (p : Problem) (program : Program p) :=
  (∀ s t s', CanonicalRelation p s t → sourceStep p s s' →
    ∃ t', WeakMatch (targetStep p program) id (observe p s) (observe p s') t t' ∧
      CanonicalRelation p s' t') ∧
  (∀ s t t', CanonicalRelation p s t → targetStep p program t t' →
    ∃ s', WeakMatch (sourceStep p) (observe p) t t' s s' ∧ CanonicalRelation p s' t')

theorem correct_iff_conditions (p : Problem) (program : Program p) :
    Correct p program ↔ CanonicalConditions p program := by
  rw [correct_iff_canonical]
  constructor
  · intro h
    exact ⟨h.sourceForth, h.targetBack⟩
  · rintro ⟨forth, back⟩
    exact ⟨fun _ _ related => related.2, forth, back⟩

abbrev CanonicalCompilationResult (p : Problem) :=
  { program : Program p // CanonicalConditions p program ∧ ProgramBuilt p program } ⊕ Rejection p

/-- Use the canonical obligations in the actual compiler construction without
choosing a relation or changing the rejected-input standard. -/
def compilerFromCanonicalCompilation
    (compile : (p : Problem) → CanonicalCompilationResult p) : VerifiedCompiler :=
  compilerFromCompilation fun p =>
    match compile p with
    | .inr rejection => .inr rejection
    | .inl candidate => .inl ⟨⟨candidate.val, CanonicalRelation p,
        (fun env atEntry => ⟨.entry env atEntry, rfl⟩),
        (fun _ _ related => related.2), candidate.property.1.1, candidate.property.1.2⟩, candidate.property.2⟩

end Fsoa.Compiler
