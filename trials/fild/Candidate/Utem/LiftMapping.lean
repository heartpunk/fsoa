import Fsoa.SymbolicRelation
import Reference.Tagged

/-! UNCHECKED WORK IN PROGRESS: not included in the Lake library roots or audit.
Retained for tomorrow; no typechecking or losslessness claim is made for this file.

Lift an existing symbolic mapping over UTEM's added context tag. The target,
valid target domain, and old source correspondence are unchanged. -/
namespace Fsoa.Fild.Utem.Lift
open Ayxg.QfAbv Futamura.Reference
variable [FPInterpretation]

def drop : Subst Γ (ResidualCtx budget Γ) := fun v => .var (.there v)

theorem eval_drop (env : Env (ResidualCtx budget Γ)) :
    Subst.eval drop env = eraseEnv env := by
  cases env with
  | cons tag tail =>
    apply SymbolicView.env_ext
    intro sort v
    rw [Subst.eval_lookup]
    rfl

def spaces (budget : Nat) (old : StateSpaces) : StateSpaces where
  source := ResidualCtx budget old.source
  target := old.target
  sourceValid := old.sourceValid.subst drop
  targetValid := old.targetValid

theorem valid_iff (budget : Nat) (old : StateSpaces) (env : Env (ResidualCtx budget old.source)) :
    (spaces budget old).sourceValid.Holds env ↔ old.sourceValid.Holds (eraseEnv env) := by
  simp only [spaces, Constraints.holds_subst, eval_drop]

def mapping (budget : Nat) {old : StateSpaces} (m : StateMapping old) : StateMapping (spaces budget old) where
  constraint := m.constraint.subst drop

theorem mapping_iff (budget : Nat) {old : StateSpaces} (m : StateMapping old)
    (source : Env (ResidualCtx budget old.source)) (target : Env old.target) :
    (mapping budget m).Relates source target ↔ m.Relates (eraseEnv source) target := by
  cases source with
  | cons tag tail =>
    simp only [StateMapping.Relates, mapping, Constraints.holds_subst, eval_drop, pairEnv, eraseEnv]

def dropPair : Subst (Γ ++ Γ) (ResidualCtx budget Γ ++ ResidualCtx budget Γ) :=
  SymbolicView.append
    (fun v => .var (leftVar (.there v)))
    (fun v => .var (rightVar (ResidualCtx budget Γ) (.there v)))

theorem eval_dropPair (left right : Env (ResidualCtx budget Γ)) :
    Subst.eval dropPair (pairEnv left right) = pairEnv (eraseEnv left) (eraseEnv right) := by
  rw [dropPair, SymbolicView.eval_append]
  apply congrArg₂ pairEnv
  · cases left with
    | cons tag tail =>
      apply SymbolicView.env_ext
      intro sort v
      simp only [Subst.eval_lookup, Eval.eval, pair_lookup_left, Env.lookup, eraseEnv]
  · cases right with
    | cons tag tail =>
      apply SymbolicView.env_ext
      intro sort v
      simp only [Subst.eval_lookup, Eval.eval, SymbolicView.lookup_right, Env.lookup, eraseEnv]

def validSource (budget : Nat) (old : StateSpaces) (source : ValidSource (spaces budget old)) : ValidSource old :=
  ⟨eraseEnv source.val, (valid_iff budget old source.val).mp source.property⟩

def quotient (budget : Nat) {old : StateSpaces} (q : SourceQuotient old) : SourceQuotient (spaces budget old) where
  equivalent := q.equivalent.subst dropPair
  equivalence := by
    have h (a b : ValidSource (spaces budget old)) :
        (q.equivalent.subst dropPair).Holds (pairEnv a.val b.val) ↔
          q.Relates (validSource budget old a).val (validSource budget old b).val := by
      simp only [Constraints.holds_subst, eval_dropPair, SourceQuotient.Relates, validSource]
    exact ⟨fun a => (h a a).mpr (q.equivalence.refl _),
      fun ab => (h _ _).mpr (q.equivalence.symm ((h _ _).mp ab)),
      fun ab bc => (h _ _).mpr (q.equivalence.trans ((h _ _).mp ab) ((h _ _).mp bc))⟩

theorem quotient_iff (budget : Nat) {old : StateSpaces} (q : SourceQuotient old)
    (left right : Env (ResidualCtx budget old.source)) :
    (quotient budget q).Relates left right ↔ q.Relates (eraseEnv left) (eraseEnv right) := by
  simp only [SourceQuotient.Relates, quotient, Constraints.holds_subst, eval_dropPair]

/-- The supplied lossless correspondence remains lossless after adding a source
context tag. This is representation adaptation, not state erasure. -/
def lossless (budget : Nat) {old : StateSpaces} {q : SourceQuotient old}
    (m : LosslessStateMapping old q) : LosslessStateMapping (spaces budget old) (quotient budget q) := by
  refine ⟨mapping budget m.val, ?_, ?_⟩
  · intro s s' t valid valid' target related
    rw [mapping_iff, mapping_iff]
    exact m.property.1 _ _ _ ((valid_iff _ _ _).mp valid)
      ((valid_iff _ _ _).mp valid') target ((quotient_iff _ _ _ _).mp related)
  · constructor
    · intro s valid
      obtain ⟨t, target, related, unique⟩ := m.property.2.forward _ ((valid_iff _ _ _).mp valid)
      exact ⟨t, target, (mapping_iff _ _ _ _).mpr related,
        fun t' valid' related' => unique t' valid' ((mapping_iff _ _ _ _).mp related')⟩
    · intro t target
      obtain ⟨s, valid, related, unique⟩ := m.property.2.backward t target
      refine ⟨Env.cons (d := tagDecl budget) 0 s, (valid_iff _ _ _).mpr valid,
        (mapping_iff _ _ _ _).mpr related, ?_⟩
      intro s' valid' related'
      exact (quotient_iff _ _ _ _).mpr
        (unique _ ((valid_iff _ _ _).mp valid') ((mapping_iff _ _ _ _).mp related'))

end Fsoa.Fild.Utem.Lift
