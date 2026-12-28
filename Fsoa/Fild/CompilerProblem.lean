import Fsoa.Compiler.Compile
import Fsoa.Fild.CompilerControl
import Fsoa.Fild.SymbolicQuotient

namespace Fsoa.Fild.CompilerProblem
open Ayxg.QfAbv Ayxg.LTS.QfAbv

/-- One FILD source-state domain and one lossless mapping shared by every
function target loaded from the binary. -/
def binaryContext [FPInterpretation] (ram : GuestPreparation.RAM) :
    Fsoa.Compiler.BinaryContext where
  spaces := CompilerMapping.spaces ram
  quotient := SymbolicQuotient.quotient ram
  mapping := SymbolicQuotient.lossless ram
  controlCtx := CompilerControl.Context
  controlView := CompilerControl.view
  entryDomain := ⟨fun _ => CompilerMapping.sourceValidExpr ram⟩

/-- The prepared binary domain is already expressed in the mapping's source
validity language, so any function can reuse its coverage proof. -/
theorem binaryEntryCovered [FPInterpretation] (ram : GuestPreparation.RAM)
    (s : Config Unit (binaryContext ram).spaces.source)
    (valid : (binaryContext ram).entryDomain.Holds s) :
    (binaryContext ram).spaces.sourceValid.Holds s.env := by
  change Eval.evalBool s.env (CompilerMapping.sourceValidExpr ram) = true at valid
  change (CompilerMapping.sourceValid ram).Holds s.env
  exact valid

end Fsoa.Fild.CompilerProblem
