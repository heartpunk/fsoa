import Fsoa.Compiler.Compile
import Fsoa.Fild.SymbolicBinding
import Fsoa.Fild.Source
import Ayxg.QfAbv.ExecutableFP

namespace Fsoa.Fild.CompilerFieldCheck
open Ayxg.QfAbv
open Fsoa.Compiler

local instance : FPInterpretation := FPInterpretation.executableChoice

private def binding := SymbolicBinding.relation GuestPreparation.exampleRAM

private def reads : Construction.InputReads (Construction.Bound binding) where
  read := fun {sort} v => match sort with
    | .bv _ => Construction.findDirectBindingInput binding v
    | _ => none

private def variableIndex : {Γ : Ctx} → {sort : TermSort} → Var Γ sort → Nat
  | _, _, .here => 0
  | _, _, .there v => variableIndex v + 1

private def missingIndex : {Γ : Ctx} → Construction.MissingInput Γ → Sum Nat Unit
  | _, .variable v => .inl (variableIndex v)
  | _, .memoryRead _ _ => .inr ()
  | _, .letBody _ missing => missingIndex missing

/-- Exercise the actual extracted entry guard against the full FILD binding. -/
def entryGuardResult : Option (Sum Nat Unit) :=
  match SourceData.Source00000000008388c0.edges.head? with
  | none => none
  | some edge =>
      match Construction.constructExpr reads edge.label.guard with
      | .ok _ => none
      | .error missing => some (missingIndex missing)

#eval entryGuardResult

/-- Check every extracted guard, retaining the program counter and first missing input. -/
def guardResults : List (Nat × Option (Sum Nat Unit)) :=
  SourceData.edges.map fun edge =>
    (edge.pc, match Construction.constructExpr reads edge.label.guard with
      | .ok _ => none
      | .error missing => some (missingIndex missing))

#eval (guardResults.length, (guardResults.filter fun result => result.2.isNone).length,
  (guardResults.filter fun result => result.2 == some (.inl 17)).length,
  (guardResults.filter fun result => result.2 != some (.inl 17)).take 10)

/-- Check whether the extracted update already writes its next control value to RIP. -/
def controlUpdateMismatches : List Nat :=
  SourceData.edges.filterMap fun edge =>
    if (matchExpr edge.nextPC (edge.label.update.toSubst (slot[17]))).isSome then none
    else some edge.pc

#eval (controlUpdateMismatches.length, controlUpdateMismatches.take 10)

end Fsoa.Fild.CompilerFieldCheck
