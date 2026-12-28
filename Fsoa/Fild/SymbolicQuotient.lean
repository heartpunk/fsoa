import Fsoa.Fild.CompilerMapping
import Fsoa.Fild.SymbolicProjection

namespace Fsoa.Fild.SymbolicQuotient
open Ayxg.QfAbv

abbrev SourcePair := SourceData.Host ++ SourceData.Host

private def leftMemory : Expr SourcePair (.array 64 8) := .var (leftVar (slot[90]))
private def rightMemory : Expr SourcePair (.array 64 8) := .var (rightVar SourceData.Host (slot[90]))

/-- Express a decoded view in terms of the actual source memory. -/
private def composeView (decode : SymbolicView A B) (read : SymbolicView Γ A) : SymbolicView Γ B :=
  fun v => (decode v).subst read

private def cpuSame (ram : GuestPreparation.RAM) : Expr SourcePair .bool :=
  let regs (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair GuestRegisters.Source :=
    SymbolicBinding.gprView memory
  let direct (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair GuestDirect.Source :=
    SymbolicBinding.directView memory
  let control (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair GuestControl.Source :=
    SymbolicBinding.controlView memory
  let flags (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair GuestFlags.Source :=
    SymbolicBinding.flagsView memory
  let cr8 (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair GuestCr8.Source :=
    SymbolicBinding.cr8View ram.layout.regions memory
  let x87 (memory : Expr SourcePair (.array 64 8)) : SymbolicView SourcePair Qemu :=
    SymbolicBinding.x87View memory
  [SymbolicView.bind (regs leftMemory) (composeView SymbolicProjection.registers (regs rightMemory))
      GuestRegisters.correspondence,
   SymbolicView.bind (direct leftMemory) (composeView SymbolicProjection.direct (direct rightMemory))
      GuestDirect.correspondence,
   SymbolicView.bind (control leftMemory) (composeView SymbolicProjection.control (control rightMemory))
      GuestControl.correspondence,
   SymbolicView.bind (flags leftMemory) (composeView SymbolicProjection.flags (flags rightMemory))
      GuestFlags.correspondence,
   SymbolicView.bind (cr8 leftMemory) (composeView SymbolicProjection.cr8 (cr8 rightMemory))
      GuestCr8.correspondence,
   SymbolicView.bind (x87 leftMemory) (composeView SymbolicProjection.x87 (x87 rightMemory))
      Fild.correspondence].foldr .boolAnd (.boolLit true)

private def ramSame (ram : GuestPreparation.RAM) :
    Expr (⟨"address", .bv 64⟩ :: SourcePair) .bool :=
  let address : Expr (⟨"address", .bv 64⟩ :: SourcePair) (.bv 64) := .var .here
  .eqBv 8 (SymbolicMemory.readRAM ram.layout.regions (leftMemory.weaken ⟨"address", .bv 64⟩) address)
    (SymbolicMemory.readRAM ram.layout.regions (rightMemory.weaken ⟨"address", .bv 64⟩) address)

/-- Equality of the retained CPU fields and every backed guest RAM byte. -/
def equivalent (ram : GuestPreparation.RAM) : Constraints SourcePair :=
  .and (.atom (cpuSame ram)) (.forallBv "address" 64 (.atom (ramSame ram)))

variable [FPInterpretation]

private theorem composeView_eval (decode : SymbolicView A B) (read : SymbolicView Γ A)
    (env : Env Γ) : Subst.eval (composeView decode read) env =
      Subst.eval decode (Subst.eval read env) := by
  apply SymbolicView.env_ext
  intro sort v
  simp only [Subst.eval_lookup, composeView, Expr.eval_subst]

private theorem eval_and (env : Env Γ) (left right : Expr Γ .bool) :
    Eval.evalBool env (.boolAnd left right) = true ↔
      Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
  simp [Eval.evalBool, Eval.eval]

private theorem eval_true (env : Env Γ) : Eval.evalBool env (.boolLit true) = true := rfl

private theorem cpuSame_iff (ram : GuestPreparation.RAM) (left right : Env SourceData.Host) :
    Eval.evalBool (pairEnv left right) (cpuSame ram) = true ↔
      GuestRegisters.project (GuestRegisters.readSource (Env.lookup left (slot[90]))) =
        GuestRegisters.project (GuestRegisters.readSource (Env.lookup right (slot[90]))) ∧
      GuestDirect.project (GuestDirect.readSource (Env.lookup left (slot[90]))) =
        GuestDirect.project (GuestDirect.readSource (Env.lookup right (slot[90]))) ∧
      GuestControl.project (GuestControl.readSource (Env.lookup left (slot[90]))) =
        GuestControl.project (GuestControl.readSource (Env.lookup right (slot[90]))) ∧
      GuestFlags.project (GuestFlags.readSource (Env.lookup left (slot[90]))) =
        GuestFlags.project (GuestFlags.readSource (Env.lookup right (slot[90]))) ∧
      GuestCr8.project (GuestCr8.readSource ram (Env.lookup left (slot[90]))) =
        GuestCr8.project (GuestCr8.readSource ram (Env.lookup right (slot[90]))) ∧
      Fild.project (readX87Memory (Env.lookup left (slot[90]))) =
        Fild.project (readX87Memory (Env.lookup right (slot[90]))) := by
  simp only [cpuSame, List.foldr, eval_and, eval_true, SymbolicView.eval_bind, composeView_eval,
    SymbolicBinding.eval_gprView, SymbolicBinding.eval_directView, SymbolicBinding.eval_controlView,
    SymbolicBinding.eval_flagsView, SymbolicBinding.eval_cr8View, SymbolicBinding.eval_x87View,
    SymbolicProjection.registers_eval, SymbolicProjection.direct_eval, SymbolicProjection.control_eval,
    SymbolicProjection.flags_eval, SymbolicProjection.cr8_eval, SymbolicProjection.x87_eval,
    GuestRegisters.correspondence_iff, GuestDirect.correspondence_iff, GuestControl.correspondence_iff,
    GuestFlags.correspondence_iff, GuestCr8.correspondence_iff, Fild.correspondence_iff,
    leftMemory, rightMemory, Eval.eval, pair_lookup_left, SymbolicView.lookup_right, and_true]

private theorem ramSame_iff (ram : GuestPreparation.RAM) (left right : Env SourceData.Host) :
    (Constraints.forallBv "address" 64 (.atom (ramSame ram))).Holds (pairEnv left right) ↔
      ram.readRAM (Env.lookup left (slot[90])) = ram.readRAM (Env.lookup right (slot[90])) := by
  simp only [Constraints.Holds, ramSame, Eval.evalBool, Eval.eval, beq_iff_eq,
    SymbolicMemory.eval_readRAM, Expr.eval_weaken, leftMemory, rightMemory,
    pair_lookup_left, SymbolicView.lookup_right, GuestMemory.Binding.readRAM]
  exact Mem.ext_iff.symm

theorem equivalent_iff (ram : GuestPreparation.RAM) (left right : Env SourceData.Host) :
    (equivalent ram).Holds (pairEnv left right) ↔ CompilerMapping.sourceEquivalent ram left right := by
  change (Eval.evalBool (pairEnv left right) (cpuSame ram) = true ∧
    (Constraints.forallBv "address" 64 (.atom (ramSame ram))).Holds (pairEnv left right)) ↔ _
  rw [cpuSame_iff, ramSame_iff]
  simp only [CompilerMapping.sourceEquivalent, GuestState.observe, GuestState.observeMemory,
    pair_eq_iff, Env.cons.injEq, and_true, and_assoc]
  rfl

def quotient (ram : GuestPreparation.RAM) : SourceQuotient (CompilerMapping.spaces ram) where
  equivalent := equivalent ram
  equivalence := {
    refl := fun source => (equivalent_iff ram source.val source.val).mpr rfl
    symm := fun h => (equivalent_iff ram _ _).mpr ((equivalent_iff ram _ _).mp h).symm
    trans := fun h k => (equivalent_iff ram _ _).mpr
      (((equivalent_iff ram _ _).mp h).trans ((equivalent_iff ram _ _).mp k)) }

/-- The full FILD host-to-guest correspondence is lossless modulo its
symbolic quotient, over the explicitly stated source and target domains. -/
def lossless (ram : GuestPreparation.RAM) :
    LosslessStateMapping (CompilerMapping.spaces ram) (quotient ram) := by
  refine ⟨CompilerMapping.mapping ram, ?_, ?_⟩
  · intro left right target _ _ _ same
    exact CompilerMapping.mapping_respects ram left right target ((equivalent_iff ram left right).mp same)
  · constructor
    · exact CompilerMapping.mapping_forward ram
    · intro target valid
      obtain ⟨source, sourceValid, related, unique⟩ := CompilerMapping.mapping_backward ram target valid
      refine ⟨source, sourceValid, related, ?_⟩
      intro other otherValid otherRelated
      exact (equivalent_iff ram other source).mpr (unique other otherValid otherRelated)

end Fsoa.Fild.SymbolicQuotient
