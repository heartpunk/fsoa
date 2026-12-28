module

public import Fsoa.Fild.SymbolicMemory
public import Fsoa.Fild.GuestPreparation

@[expose] public section

namespace Fsoa.Fild.SymbolicBinding
open Ayxg.QfAbv

/-- Symbolic little-endian load from actual host memory. -/
abbrev word (extra : Nat) (memory : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64)) :=
  ByteMemory.loadLE extra memory address

def atCPU (extra offset : Nat) (memory : Expr Γ (.array 64 8)) :=
  word extra memory (.bvLit 64 (cpuBase + offset))

variable [FPInterpretation]

theorem eval_word2 (memory : Expr Γ (.array 64 8)) (env : Env Γ) (address : Nat) :
    Eval.eval env (word 1 memory (.bvLit 64 address)) =
      readWord 2 (Eval.eval env memory) address := by
  rw [ByteMemory.eval_loadLE]
  simp [ByteMemory.loadValue, ByteMemory.Width, readWord, List.range_succ,
    Eval.eval, Eval.BvBinOp.apply, BitVec.ofNat_add]

theorem eval_word4 (memory : Expr Γ (.array 64 8)) (env : Env Γ) (address : Nat) :
    Eval.eval env (word 3 memory (.bvLit 64 address)) =
      readWord 4 (Eval.eval env memory) address := by
  rw [ByteMemory.eval_loadLE]
  simp [ByteMemory.loadValue, ByteMemory.Width, readWord, List.range_succ,
    Eval.eval, Eval.BvBinOp.apply, BitVec.ofNat_add]

theorem eval_word8 (memory : Expr Γ (.array 64 8)) (env : Env Γ) (address : Nat) :
    Eval.eval env (word 7 memory (.bvLit 64 address)) =
      readWord 8 (Eval.eval env memory) address := by
  rw [ByteMemory.eval_loadLE]
  simp [ByteMemory.loadValue, ByteMemory.Width, readWord, List.range_succ,
    Eval.eval, Eval.BvBinOp.apply, BitVec.ofNat_add]

set_option exponentiation.threshold 1024 in
theorem eval_word64 (memory : Expr Γ (.array 64 8)) (env : Env Γ) (address : Nat) :
    Eval.eval env (word 63 memory (.bvLit 64 address)) =
      readWord 64 (Eval.eval env memory) address := by
  rw [ByteMemory.eval_loadLE]
  simp [ByteMemory.loadValue, ByteMemory.Width, readWord, List.range_succ,
    Eval.eval, Eval.BvBinOp.apply, BitVec.ofNat_add]

def gprView (memory : Expr Γ (.array 64 8)) : SymbolicView Γ GuestRegisters.Source :=
  view![atCPU 7 0 memory,
        atCPU 7 8 memory,
        atCPU 7 16 memory,
        atCPU 7 24 memory,
        atCPU 7 32 memory,
        atCPU 7 40 memory,
        atCPU 7 48 memory,
        atCPU 7 56 memory,
        atCPU 7 64 memory,
        atCPU 7 72 memory,
        atCPU 7 80 memory,
        atCPU 7 88 memory,
        atCPU 7 96 memory,
        atCPU 7 104 memory,
        atCPU 7 112 memory,
        atCPU 7 120 memory,
        atCPU 7 256 memory]

def directView (memory : Expr Γ (.array 64 8)) : SymbolicView Γ GuestDirect.Source :=
  view![atCPU 63 960 memory,
        atCPU 63 1024 memory,
        atCPU 63 1088 memory,
        atCPU 63 1152 memory,
        atCPU 63 1216 memory,
        atCPU 63 1280 memory,
        atCPU 63 1344 memory,
        atCPU 63 1408 memory,
        atCPU 63 1472 memory,
        atCPU 63 1536 memory,
        atCPU 63 1600 memory,
        atCPU 63 1664 memory,
        atCPU 63 1728 memory,
        atCPU 63 1792 memory,
        atCPU 63 1856 memory,
        atCPU 63 1920 memory,
        atCPU 63 1984 memory,
        atCPU 63 2048 memory,
        atCPU 63 2112 memory,
        atCPU 63 2176 memory,
        atCPU 63 2240 memory,
        atCPU 63 2304 memory,
        atCPU 63 2368 memory,
        atCPU 63 2432 memory,
        atCPU 63 2496 memory,
        atCPU 63 2560 memory,
        atCPU 63 2624 memory,
        atCPU 63 2688 memory,
        atCPU 63 2752 memory,
        atCPU 63 2816 memory,
        atCPU 63 2880 memory,
        atCPU 63 2944 memory,
        atCPU 7 3080 memory,
        atCPU 7 3088 memory,
        atCPU 7 3096 memory,
        atCPU 7 3104 memory,
        atCPU 7 3112 memory,
        atCPU 7 3120 memory,
        atCPU 7 3128 memory,
        atCPU 7 3136 memory,
        atCPU 1 312 memory,
        atCPU 1 336 memory,
        atCPU 1 360 memory,
        atCPU 1 384 memory,
        atCPU 1 408 memory,
        atCPU 1 432 memory,
        atCPU 7 416 memory,
        atCPU 7 440 memory,
        atCPU 7 552 memory,
        atCPU 7 568 memory,
        atCPU 7 576 memory,
        atCPU 7 584 memory]

def controlView (memory : Expr Γ (.array 64 8)) : SymbolicView Γ GuestControl.Source :=
  view![atCPU 7 264 memory,
        atCPU 3 300 memory,
        atCPU 3 944 memory]

def flagsView (memory : Expr Γ (.array 64 8)) : SymbolicView Γ GuestFlags.Source :=
  view![atCPU 7 264 memory,
        atCPU 7 272 memory,
        atCPU 7 280 memory,
        atCPU 7 288 memory,
        atCPU 3 296 memory]

/-- Host offset of the low eight bytes of physical x87 payload zero. -/
def x87Payload0LowOffset : Nat := 752

/-- Does a symbolic host address touch the first x87 payload's low bytes? -/
def x87Payload0LowAlias (address : Expr Γ (.bv 64)) : Expr Γ .bool :=
  SymbolicMemory.containsBounds (.bvLit 64 (cpuBase + x87Payload0LowOffset))
    (.bvLit 64 (cpuBase + x87Payload0LowOffset + 7)) address

theorem eval_x87Payload0LowAlias (address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.evalBool env (x87Payload0LowAlias address) = true ↔
      cpuBase + x87Payload0LowOffset ≤ (Eval.eval env address).toNat ∧
      (Eval.eval env address).toNat ≤ cpuBase + x87Payload0LowOffset + 7 := by
  simpa [x87Payload0LowAlias, Eval.eval, cpuBase, x87Payload0LowOffset,
    BitVec.toNat_ofNat] using
    (SymbolicMemory.eval_containsBounds (.bvLit 64 (cpuBase + x87Payload0LowOffset))
      (.bvLit 64 (cpuBase + x87Payload0LowOffset + 7)) address env)

/-- Equal effective addresses read the same byte from the host memory that
backs the x87 view. The equality is an ordinary AYXG guard. -/
theorem x87Payload0Low_sameByte (memory : Expr Γ (.array 64 8))
    (address : Expr Γ (.bv 64)) (env : Env Γ)
    (h : Eval.evalBool env (.eqBv 64 address
      (.bvLit 64 (cpuBase + x87Payload0LowOffset))) = true) :
    Eval.eval env (.select 64 8 memory address) =
      Eval.eval env (.select 64 8 memory (.bvLit 64 (cpuBase + x87Payload0LowOffset))) := by
  have equal : Eval.eval env address = BitVec.ofNat 64 (cpuBase + x87Payload0LowOffset) := by
    simpa [Eval.evalBool, Eval.eval] using h
  simp [Eval.eval, equal]

def x87View (memory : Expr Γ (.array 64 8)) : SymbolicView Γ Qemu :=
  view![atCPU 7 x87Payload0LowOffset memory,
        atCPU 7 768 memory,
        atCPU 7 784 memory,
        atCPU 7 800 memory,
        atCPU 7 816 memory,
        atCPU 7 832 memory,
        atCPU 7 848 memory,
        atCPU 7 864 memory,
        atCPU 1 760 memory,
        atCPU 1 776 memory,
        atCPU 1 792 memory,
        atCPU 1 808 memory,
        atCPU 1 824 memory,
        atCPU 1 840 memory,
        atCPU 1 856 memory,
        atCPU 1 872 memory,
        atCPU 3 736 memory,
        atCPU 7 744 memory,
        atCPU 1 740 memory,
        atCPU 1 742 memory,
        atCPU 1 880 memory,
        atCPU 1 882 memory,
        atCPU 1 884 memory,
        atCPU 7 888 memory,
        atCPU 7 896 memory,
        atCPU 7 904 memory,
        atCPU 7 912 memory,
        atCPU 1 920 memory]

theorem eval_gprView (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (gprView memory) env = GuestRegisters.readSource (Eval.eval env memory) := by
  simp only [gprView, SymbolicView.cons, Subst.eval, atCPU,
    eval_word8, GuestRegisters.readSource]

theorem eval_directView (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (directView memory) env = GuestDirect.readSource (Eval.eval env memory) := by
  simp only [directView, SymbolicView.cons, Subst.eval, atCPU,
    eval_word2, eval_word8, eval_word64, GuestDirect.readSource]

theorem eval_controlView (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (controlView memory) env = GuestControl.readSource (Eval.eval env memory) := by
  simp only [controlView, SymbolicView.cons, Subst.eval, atCPU,
    eval_word4, eval_word8, GuestControl.readSource]

theorem eval_flagsView (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (flagsView memory) env = GuestFlags.readSource (Eval.eval env memory) := by
  simp only [flagsView, SymbolicView.cons, Subst.eval, atCPU,
    eval_word4, eval_word8, GuestFlags.readSource]

theorem eval_x87View (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (x87View memory) env = readX87Memory (Eval.eval env memory) := by
  simp only [x87View, x87Payload0LowOffset, SymbolicView.cons, Subst.eval, atCPU,
    eval_word2, eval_word4, eval_word8, readX87Memory]

/-- Dynamic host pointer loads use the same symbolic little-endian load. -/
theorem eval_word8_at (memory : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64))
    (env : Env Γ) :
    Eval.eval env (word 7 memory address) =
      readWord 8 (Eval.eval env memory) (Eval.eval env address).toNat := by
  have h := eval_word8 memory env (Eval.eval env address).toNat
  rw [ByteMemory.eval_loadLE] at h ⊢
  simpa [Eval.eval] using h

theorem eval_word8_offset (memory : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64))
    (offset : Nat) (env : Env Γ) :
    Eval.eval env (word 7 memory (.bvBin .add 64 address (.bvLit 64 offset))) =
      readWord 8 (Eval.eval env memory) ((Eval.eval env address).toNat + offset) := by
  have h := eval_word8 memory env ((Eval.eval env address).toNat + offset)
  rw [ByteMemory.eval_loadLE] at h ⊢
  simpa [Eval.eval, Eval.BvBinOp.apply, BitVec.ofNat_add] using h

/-- Symbolic APIC and virtual-APIC reads, using the SAME RAM mapping as the
retained memory. No independently supplied decoded CR8 inputs. -/
def cr8View (regions : List GuestMemory.Region) (memory : Expr Γ (.array 64 8)) :
    SymbolicView Γ GuestCr8.Source :=
  let flags := atCPU 3 308 memory
  let ctl := atCPU 3 13616 memory
  let virtual := Expr.boolNot (.eqBv 32 (.bvBin .and 32 flags (.bvLit 32 8)) (.bvLit 32 0))
  let apic := atCPU 7 (32960 - 16496) memory
  let vapic := word 7 memory (.bvBin .add 64 apic (.bvLit 64 664))
  let active := Expr.boolAnd (.boolNot virtual) (.boolNot (.eqBv 64 apic (.bvLit 64 0)))
  let enabled := Expr.boolAnd active (.boolNot (.eqBv 64 vapic (.bvLit 64 0)))
  view![flags, ctl, active, enabled,
    Expr.ite (.boolAnd active (.eqBv 64 vapic (.bvLit 64 0)))
      (.select 64 8 memory (.bvBin .add 64 apic (.bvLit 64 454))) (.bvLit 8 0),
    Expr.ite enabled (SymbolicMemory.readRAM regions memory vapic) (.bvLit 8 0)]


theorem eval_cr8View (ram : GuestPreparation.RAM)
    (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Subst.eval (cr8View ram.layout.regions memory) env =
      GuestCr8.readSource ram (Eval.eval env memory) := by
  simp only [cr8View, SymbolicView.cons, Subst.eval, atCPU,
    eval_word4, eval_word8, eval_word8_offset, SymbolicMemory.eval_readRAM,
    Eval.eval, Eval.BvBinOp.apply, Eval.memLoad]
  unfold GuestCr8.readSource GuestCr8.virtualInterrupts GuestCr8.apicPointer
  split <;> rename_i hvirt
  · simp_all [BitVec.ofNat_add]
  · split <;> rename_i hapic
    · simp_all [GuestMemory.Binding.readRAM]
    · split <;> rename_i hvapic
      · simp_all
      · simp_all


abbrev Joint := SourceData.Host ++ GuestState.Target

def hostMemory : Expr Joint (.array 64 8) := .var (leftVar (slot[90]))

def targetView : SymbolicView Joint GuestState.Target :=
  fun v => .var (rightVar SourceData.Host v)

abbrev MemoryCtx : Ctx := [⟨"mem", .array 64 8⟩]
abbrev FromX87 : Ctx := X87 ++ MemoryCtx
abbrev FromCr8 : Ctx := GuestCr8.Target ++ FromX87
abbrev FromFlags : Ctx := GuestFlags.Target ++ FromCr8
abbrev FromControl : Ctx := GuestControl.Target ++ FromFlags
abbrev FromDirect : Ctx := GuestDirect.Target ++ FromControl

theorem eval_targetView (host : Env SourceData.Host) (target : Env GuestState.Target) :
    Subst.eval targetView (pairEnv host target) = target := by
  exact SymbolicView.eval_right host target

def gprTarget : SymbolicView Joint GuestRegisters.Target := SymbolicView.take GuestRegisters.Target targetView
def afterGpr : SymbolicView Joint FromDirect := SymbolicView.drop GuestRegisters.Target targetView

def directTarget : SymbolicView Joint GuestDirect.Target := SymbolicView.take GuestDirect.Target afterGpr
def afterDirect : SymbolicView Joint FromControl := SymbolicView.drop GuestDirect.Target afterGpr

def controlTarget : SymbolicView Joint GuestControl.Target := SymbolicView.take GuestControl.Target afterDirect
def afterControl : SymbolicView Joint FromFlags := SymbolicView.drop GuestControl.Target afterDirect

def flagsTarget : SymbolicView Joint GuestFlags.Target := SymbolicView.take GuestFlags.Target afterControl
def afterFlags : SymbolicView Joint FromCr8 := SymbolicView.drop GuestFlags.Target afterControl

def cr8Target : SymbolicView Joint GuestCr8.Target := SymbolicView.take GuestCr8.Target afterFlags
def afterCr8 : SymbolicView Joint FromX87 := SymbolicView.drop GuestCr8.Target afterFlags

def x87Target : SymbolicView Joint X87 := SymbolicView.take X87 afterCr8
def afterX87 : SymbolicView Joint MemoryCtx := SymbolicView.drop X87 afterCr8

def guestMemory : Expr Joint (.array 64 8) := afterX87 .here

/-- Inspectable register and split x87 correspondences used by the same
mapping as the remaining guest fields. -/
def gprConstraint : Expr Joint .bool :=
  SymbolicView.bind (gprView hostMemory) gprTarget GuestRegisters.correspondence

def x87Constraint : Expr Joint .bool :=
  SymbolicView.bind (x87View hostMemory) x87Target Fild.correspondence

/-- All CPU equalities are bound to source-memory expressions and actual target
slots before evaluation. The existing component constraints are reused verbatim. -/
def cpuRelation (ram : GuestPreparation.RAM) : Expr Joint .bool :=
  [gprConstraint,
   SymbolicView.bind (directView hostMemory) directTarget GuestDirect.correspondence,
   SymbolicView.bind (controlView hostMemory) controlTarget GuestControl.correspondence,
   SymbolicView.bind (flagsView hostMemory) flagsTarget GuestFlags.correspondence,
   SymbolicView.bind (cr8View ram.layout.regions hostMemory) cr8Target GuestCr8.correspondence,
   x87Constraint].foldr
    .boolAnd (.boolLit true)

/-- Complete source-host to guest-state constraints. The indexed AYXG family
covers all retained RAM without adding a target-state slot. -/
def relation (ram : GuestPreparation.RAM) : Constraints Joint :=
  Constraints.cons (cpuRelation ram)
    (SymbolicMemory.ramConstraints ram.layout.regions hostMemory guestMemory)

/-- The actual FILD host-to-guest correspondence as a generic state mapping.
The domains are independently specified; this does not assert losslessness. -/
def stateMapping (ram : GuestPreparation.RAM)
    (sourceValid : Constraints SourceData.Host) (targetValid : Constraints GuestState.Target) :
    StateMapping ⟨SourceData.Host, GuestState.Target, sourceValid, targetValid⟩ :=
  ⟨relation ram⟩

private theorem eval_and (env : Env Γ) (a b : Expr Γ .bool) :
    Eval.evalBool env (.boolAnd a b) = true ↔
      Eval.evalBool env a = true ∧ Eval.evalBool env b = true := by
  simp [Eval.evalBool, Eval.eval]

private theorem eval_true (env : Env Γ) :
    Eval.evalBool env (.boolLit true) = true := rfl

private theorem eval_hostMemory (host : Env SourceData.Host) (target : Env GuestState.Target) :
    Eval.eval (pairEnv host target) hostMemory = Env.lookup host (slot[90]) := by
  exact pair_lookup_left host target (slot[90])

/-- The fully symbolic formula means exactly the EXISTING state correspondence.
No additional validity assumption, admitted-input restriction, or new axiom. -/
theorem relation_iff (ram : GuestPreparation.RAM)
    (source : Ayxg.LTS.QfAbv.Config Nat SourceData.Host) (target : Env GuestState.Target) :
    (relation ram).Holds (pairEnv source.env target) ↔
      GuestState.Relates ram source target := by
  obtain ⟨gpr, rest, rfl⟩ := exists_pair (A := GuestRegisters.Target) target
  obtain ⟨direct, rest, rfl⟩ := exists_pair (A := GuestDirect.Target) rest
  obtain ⟨control, rest, rfl⟩ := exists_pair (A := GuestControl.Target) rest
  obtain ⟨flags, rest, rfl⟩ := exists_pair (A := GuestFlags.Target) rest
  obtain ⟨cr8, rest, rfl⟩ := exists_pair (A := GuestCr8.Target) rest
  obtain ⟨x87, memory, rfl⟩ := exists_pair (A := X87) rest
  cases memory with | cons bytes memory =>
    cases memory
    rw [relation, Constraints.holds_cons, SymbolicMemory.ramConstraints_iff]
    have memEval : Eval.eval
        (pairEnv source.env (pairEnv gpr (pairEnv direct (pairEnv control
          (pairEnv flags (pairEnv cr8 (pairEnv x87 (.cons bytes .nil)))))))) guestMemory = bytes := by
      unfold guestMemory
      rw [← Subst.eval_lookup]
      simp only [afterX87, afterCr8, afterFlags, afterControl, afterDirect, afterGpr,
        SymbolicView.eval_drop, eval_targetView, split_pair, Env.lookup]
    simp only [cpuRelation, gprConstraint, x87Constraint, List.foldr, eval_and, SymbolicView.eval_bind,
      eval_gprView, eval_directView, eval_controlView, eval_flagsView, eval_cr8View, eval_x87View,
      eval_hostMemory, gprTarget, directTarget, controlTarget, flagsTarget, cr8Target, x87Target,
      afterGpr, afterDirect, afterControl, afterFlags, afterCr8,
      SymbolicView.eval_take, SymbolicView.eval_drop, eval_targetView,
      split_pair, memEval, GuestState.Relates, sourceRead, GuestMemory.Binding.readRAM]
    simp only [eval_true, and_true, and_assoc, eq_comm]
    rfl

/-- The generic mapping refers to the same existing FILD correspondence. -/
theorem stateMapping_relates_iff (ram : GuestPreparation.RAM)
    (sourceValid : Constraints SourceData.Host) (targetValid : Constraints GuestState.Target)
    (source : Ayxg.LTS.QfAbv.Config Nat SourceData.Host) (target : Env GuestState.Target) :
    (stateMapping ram sourceValid targetValid).Relates source.env target ↔
      GuestState.Relates ram source target :=
  relation_iff ram source target

end Fsoa.Fild.SymbolicBinding
