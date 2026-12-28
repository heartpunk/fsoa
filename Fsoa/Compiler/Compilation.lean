module

public import Fsoa.Compiler

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv
variable [FPInterpretation]

/-- The successful compilation goal, with the existing weak-bisimulation fields
exposed so program construction and its proof remain one obligation. -/
abbrev CertifiedProgram (p : Problem) :=
  Σ program : Program p,
    { R : SourceState p → Env p.target → Prop //
      (∀ env, p.AtEntry ⟨(), env⟩ →
        R ⟨(), env⟩ (observe p ⟨(), env⟩)) ∧
      (∀ s t, R s t → observe p s = t) ∧
      (∀ s t s', R s t → sourceStep p s s' →
        ∃ t', WeakMatch (targetStep p program) id (observe p s) (observe p s') t t' ∧ R s' t') ∧
      (∀ s t t', R s t → targetStep p program t t' →
        ∃ s', WeakMatch (sourceStep p) (observe p) t t' s s' ∧ R s' t') }

/-- The expanded certificate proves exactly the original correctness contract. -/
theorem CertifiedProgram.correct (candidate : CertifiedProgram p) : Correct p candidate.1 := by
  rcases candidate with ⟨program, R, initial, agrees, forth, back⟩
  exact ⟨R, initial, ⟨agrees, forth, back⟩⟩

/-- Conversely, exposing these fields adds no new semantic obligation. -/
theorem certified_iff_correct (p : Problem) (program : Program p) :
    (∃ candidate : CertifiedProgram p, candidate.1 = program) ↔ Correct p program := by
  constructor
  · rintro ⟨candidate, rfl⟩
    exact candidate.correct
  · rintro ⟨R, initial, bisim⟩
    exact ⟨⟨program, R, initial, bisim.agrees, bisim.sourceForth, bisim.targetBack⟩, rfl⟩

abbrev CompilationResult (p : Problem) := { candidate : CertifiedProgram p // ProgramBuilt p candidate.1 } ⊕ Rejection p

def eraseCertificate (result : CompilationResult p) : Result p :=
  match result with
  | .inl candidate => .compiled candidate.val.1
  | .inr rejection => .rejected rejection

/-- Executable outer wiring. The compilation function argument is still to be implemented;
this definition neither chooses a program nor assumes one exists. -/
def compilerFromCompilation (compile : (p : Problem) → CompilationResult p) : VerifiedCompiler where
  run p := eraseCertificate (compile p)
  sound := by
    intro p program returned
    cases h : compile p with
    | inl candidate =>
      simp only [h, eraseCertificate, Result.compiled.injEq] at returned
      subst program
      exact candidate.val.correct
    | inr rejection =>
      simp only [h, eraseCertificate] at returned
      cases returned
  constructed := by
    intro p program returned
    cases h : compile p with
    | inl candidate =>
      simp only [h, eraseCertificate, Result.compiled.injEq] at returned
      subst program
      exact candidate.property
    | inr rejection =>
      simp only [h, eraseCertificate] at returned
      cases returned
  complete := fun p possible =>
    success_of_realizable (fun p => eraseCertificate (compile p)) p possible

end Fsoa.Compiler
