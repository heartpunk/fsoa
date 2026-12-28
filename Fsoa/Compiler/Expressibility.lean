module

public import Fsoa.Compiler.LocalCoverage

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv
variable [FPInterpretation]

abbrev InputIssue (p : Problem) := Construction.InputIssue p.source p.target

/-- Diagnostics and successful compilation share the same constructor. -/
def recognizeInputsOutputs (p : Problem) : Except (InputIssue p) (BuiltProgram p) :=
  constructProgram p

theorem recognize_of_locally_covered (p : Problem) (covered : LocallyCovered p) :
    ∃ compiled, recognizeInputsOutputs p = .ok compiled :=
  compile_of_locally_covered p covered

/-- Missing inputs are a limitation of this pass, not a proof of impossibility. -/
theorem input_issue_not_locally_covered {p : Problem} {issue : InputIssue p}
    (failed : recognizeInputsOutputs p = .error issue) : ¬ LocallyCovered p := by
  intro covered
  obtain ⟨compiled, success⟩ := recognize_of_locally_covered p covered
  rw [failed] at success
  cases success

end Fsoa.Compiler
