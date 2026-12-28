import Fsoa.Fild.SymbolicBinding
import Fsoa.Fild.SymbolicApic
import Fsoa.Fild.GuestRepresentative.Preparation

namespace Fsoa.Fild.CompilerMapping
open Ayxg.QfAbv

private def targetView : SymbolicView GuestState.Target GuestState.Target := fun v => .var v
private abbrev MemoryCtx : Ctx := [⟨"mem", .array 64 8⟩]
private abbrev AfterCr8 := X87 ++ MemoryCtx
private abbrev AfterFlags := GuestCr8.Target ++ AfterCr8
private abbrev AfterControl := GuestFlags.Target ++ AfterFlags
private abbrev AfterDirect := GuestControl.Target ++ AfterControl
private abbrev AfterGpr := GuestDirect.Target ++ AfterDirect
private def afterGpr : SymbolicView GuestState.Target AfterGpr := SymbolicView.drop GuestRegisters.Target targetView
private def afterDirect : SymbolicView GuestState.Target AfterDirect := SymbolicView.drop GuestDirect.Target afterGpr
private def control : SymbolicView GuestState.Target GuestControl.Target := SymbolicView.take GuestControl.Target afterDirect
private def afterControl : SymbolicView GuestState.Target AfterControl := SymbolicView.drop GuestControl.Target afterDirect
private def afterFlags : SymbolicView GuestState.Target AfterFlags := SymbolicView.drop GuestFlags.Target afterControl
private def cr8 : SymbolicView GuestState.Target GuestCr8.Target := SymbolicView.take GuestCr8.Target afterFlags
private def afterCr8 : SymbolicView GuestState.Target AfterCr8 := SymbolicView.drop GuestCr8.Target afterFlags
private def x87 : SymbolicView GuestState.Target X87 := SymbolicView.take X87 afterCr8
private def memory : SymbolicView GuestState.Target MemoryCtx := SymbolicView.drop X87 afterCr8

/-- Whether a guest byte belongs to one of the supplied RAM regions. -/
private def covered (regions : List GuestMemory.Region) (address : Expr Γ (.bv 64)) : Expr Γ .bool :=
  regions.foldr (fun region rest => .boolOr (SymbolicMemory.contains region address) rest) (.boolLit false)

private theorem covered_iff [FPInterpretation] (regions : List GuestMemory.Region)
    (address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.evalBool env (covered regions address) = true ↔
      ∃ region ∈ regions, region.containsGuest (Eval.eval env address).toNat := by
  induction regions with
  | nil => simp [covered, Eval.evalBool, Eval.eval]
  | cons region rest ih =>
    simp only [covered, List.foldr_cons] at *
    simp only [Eval.evalBool, Eval.eval, Bool.or_eq_true, List.mem_cons, exists_eq_or_imp] at *
    rw [← Eval.evalBool, SymbolicMemory.eval_contains]
    change Eval.evalBool env (covered rest address) = true ↔ _ at ih
    exact or_congr_right ih

private theorem noBacking_iff (regions : List GuestMemory.Region) (address : Nat) :
    GuestMemory.backing regions address = none ↔
      ∀ region ∈ regions, ¬ region.containsGuest address := by
  induction regions with
  | nil => simp [GuestMemory.backing]
  | cons region rest ih =>
    by_cases inside : region.containsGuest address <;>
      simp [GuestMemory.backing, inside, ih]

private def memoryValid (ram : GuestPreparation.RAM) :
    Expr (⟨"address", .bv 64⟩ :: GuestState.Target) .bool :=
  .boolOr (covered ram.layout.regions (.var .here))
    (.eqBv 8 (.select 64 8 ((memory .here).weaken ⟨"address", .bv 64⟩) (.var .here)) (.bvLit 8 0))

private theorem memoryValid_iff [FPInterpretation] (ram : GuestPreparation.RAM)
    (target : Env GuestState.Target) :
    (Constraints.forallBv "address" 64 (.atom (memoryValid ram))).Holds target ↔
      GuestMemory.Representable ram.layout.regions (Eval.eval target (memory .here)) := by
  simp only [Constraints.Holds, GuestMemory.Representable, memoryValid, Eval.evalBool,
    Eval.eval, Expr.eval_weaken, Eval.memLoad, Bool.or_eq_true, beq_iff_eq, noBacking_iff]
  have present (index : BitVec 64) :
      Eval.eval (.cons (d := ⟨"address", .bv 64⟩) index target)
          (covered ram.layout.regions (.var .here)) = true ↔
        ∃ region ∈ ram.layout.regions, region.containsGuest index.toNat := by
    simpa [Eval.evalBool, Eval.eval, Env.lookup] using
      (covered_iff ram.layout.regions (.var .here) (.cons (d := ⟨"address", .bv 64⟩) index target))
  simp only [present]
  constructor
  · intro h address absent
    rcases h address with present | zero
    · obtain ⟨region, member, inside⟩ := present
      exact False.elim (absent region member inside)
    · exact zero
  · intro h address
    by_cases present : ∃ region ∈ ram.layout.regions, region.containsGuest address.toNat
    · exact Or.inl present
    · exact Or.inr (h address (by simpa using present))

/-- The target domain already fixed by the FILD guest-state model, expressed
as AYXG constraints, including the outside-region RAM convention. -/
def targetValid (ram : GuestPreparation.RAM) : Constraints GuestState.Target :=
  .and (.atom (GuestControl.targetValid.subst control)) <|
    .and (.atom (GuestCr8.targetValid.subst cr8)) <|
      .and (.atom (Fild.targetValid.subst x87)) <| .forallBv "address" 64 (.atom (memoryValid ram))

theorem targetValid_iff [FPInterpretation] (ram : GuestPreparation.RAM)
    (target : Env GuestState.Target) :
    (targetValid ram).Holds target ↔ GuestState.TargetValid ram target := by
  change (Eval.evalBool target (GuestControl.targetValid.subst control) = true ∧
      Eval.evalBool target (GuestCr8.targetValid.subst cr8) = true ∧
      Eval.evalBool target (Fild.targetValid.subst x87) = true ∧
      (Constraints.forallBv "address" 64 (.atom (memoryValid ram))).Holds target) ↔ _
  rw [memoryValid_iff]
  simp only [Eval.evalBool, Expr.eval_subst, GuestState.TargetValid]
  have identity : Subst.eval targetView target = target := SymbolicView.eval_vars target
  simp only [control, cr8, x87, afterGpr, afterDirect, afterControl, afterFlags, afterCr8,
    SymbolicView.eval_take, SymbolicView.eval_drop, identity]
  rw [← GuestControl.targetValid_iff]
  simp only [Eval.evalBool]
  rw [← Subst.eval_lookup memory target .here]
  simp only [memory, afterCr8, afterFlags, afterControl, afterDirect, afterGpr,
    SymbolicView.eval_drop, identity]

/-- Fixed FILD fixture bytes, expressed against the symbolic host memory. -/
private def staticValid (memory : Expr Γ (.array 64 8)) : List (Nat × BitVec 8) → Expr Γ .bool
  | [] => .boolLit true
  | (address, value) :: rest =>
      .boolAnd (.eqBv 8 (.select 64 8 memory (.bvLit 64 address)) (.bvLit 8 value.toNat))
        (staticValid memory rest)

private theorem staticValid_iff [FPInterpretation] (memory : Expr Γ (.array 64 8))
    (bytes : List (Nat × BitVec 8)) (env : Env Γ) :
    Eval.evalBool env (staticValid memory bytes) = true ↔
      ∀ address value, (address, value) ∈ bytes →
        Eval.eval env memory (BitVec.ofNat 64 address) = value := by
  induction bytes with
  | nil => simp [staticValid, Eval.evalBool, Eval.eval]
  | cons byte rest ih =>
    rcases byte with ⟨address, value⟩
    have ih' : Eval.eval env (staticValid memory rest) = true ↔
        ∀ address value, (address, value) ∈ rest →
          Eval.eval env memory (BitVec.ofNat 64 address) = value := ih
    simp [staticValid, Eval.evalBool, Eval.eval, Eval.memLoad, ih']
    constructor
    · rintro ⟨head, tail⟩ a v (⟨rfl, rfl⟩ | member)
      · exact head
      · exact tail a v member
    · intro all
      exact ⟨all address value (Or.inl ⟨rfl, rfl⟩),
        fun a v member => all a v (Or.inr member)⟩

/-- Check address-space bounds without 64-bit addition wrapping. -/
private def within (address : Expr Γ (.bv 64)) (amount : Nat) : Expr Γ .bool :=
  .bvUle 65 (.bvBin .add 65 (.zeroExt 64 1 address) (.bvLit 65 amount)) (.bvLit 65 (2^64))

private theorem within_iff [FPInterpretation] (address : Expr Γ (.bv 64))
    (amount : Nat) (small : amount < 2^64) (env : Env Γ) :
    Eval.evalBool env (within address amount) = true ↔
      (Eval.eval env address).toNat + amount ≤ 2^64 := by
  have valueBound := (Eval.eval env address).isLt
  have wideBound : (Eval.eval env address).toNat < 2^65 := by omega
  have amountBound : amount < 2^65 := by omega
  have sumBound : (Eval.eval env address).toNat + amount < 2^65 := by omega
  norm_num at wideBound amountBound sumBound
  simp [within, Eval.evalBool, Eval.eval, Eval.BvBinOp.apply, BitVec.ule,
    BitVec.toNat_add, BitVec.toNat_setWidth, BitVec.toNat_ofNat,
    Nat.mod_eq_of_lt wideBound, Nat.mod_eq_of_lt amountBound, Nat.mod_eq_of_lt sumBound]

section Backing
variable [FPInterpretation]

private def apicBacked (ram : GuestPreparation.RAM) (memory : Expr Γ (.array 64 8)) : Expr Γ .bool :=
  let flags := SymbolicBinding.atCPU 3 308 memory
  let virtual := Expr.boolNot (.eqBv 32 (.bvBin .and 32 flags (.bvLit 32 8)) (.bvLit 32 0))
  let apic := SymbolicBinding.atCPU 7 (32960 - 16496) memory
  let vapic := SymbolicBinding.word 7 memory (.bvBin .add 64 apic (.bvLit 64 664))
  let bytes := (List.range 5).foldr (fun i rest =>
    .boolAnd (covered ram.layout.regions (.bvBin .add 64 vapic (.bvLit 64 i))) rest) (.boolLit true)
  .boolOr virtual (.boolOr (.eqBv 64 apic (.bvLit 64 0))
    (.boolAnd (within apic 672) (.boolOr (.eqBv 64 vapic (.bvLit 64 0))
      (.boolAnd (within vapic 5) bytes))))

private theorem eval_or (env : Env Γ) (a b : Expr Γ .bool) :
    Eval.evalBool env (.boolOr a b) = true ↔
      Eval.evalBool env a = true ∨ Eval.evalBool env b = true := by
  simp [Eval.evalBool, Eval.eval]

private theorem eval_and (env : Env Γ) (a b : Expr Γ .bool) :
    Eval.evalBool env (.boolAnd a b) = true ↔
      Eval.evalBool env a = true ∧ Eval.evalBool env b = true := by
  simp [Eval.evalBool, Eval.eval]

omit [FPInterpretation] in
private theorem backing_exists_iff (regions : List GuestMemory.Region) (address : Nat) :
    (∃ p, GuestMemory.backing regions address = some p) ↔
      ∃ r ∈ regions, r.containsGuest address := by
  induction regions with
  | nil => simp [GuestMemory.backing]
  | cons r rest ih =>
    by_cases present : r.containsGuest address <;> simp [GuestMemory.backing, present, ih]

private theorem virtual_iff (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Eval.evalBool env (Expr.boolNot (.eqBv 32
      (.bvBin .and 32 (SymbolicBinding.atCPU 3 308 memory) (.bvLit 32 8)) (.bvLit 32 0))) = true ↔
      GuestCr8.virtualInterrupts (Eval.eval env memory) = true := by
  simp [Eval.evalBool, Eval.eval, Eval.BvBinOp.apply, SymbolicBinding.atCPU,
    SymbolicBinding.eval_word4, GuestCr8.virtualInterrupts]

private theorem coveredFold_iff (regions : List GuestMemory.Region) (base : Expr Γ (.bv 64))
    (indices : List Nat) (env : Env Γ) :
    Eval.evalBool env (indices.foldr (fun i rest =>
      .boolAnd (covered regions (.bvBin .add 64 base (.bvLit 64 i))) rest) (.boolLit true)) = true ↔
    ∀ i ∈ indices, ∃ r ∈ regions,
      r.containsGuest (Eval.eval env (.bvBin .add 64 base (.bvLit 64 i))).toNat := by
  induction indices with
  | nil => simp [Eval.evalBool, Eval.eval]
  | cons i rest ih =>
    simp only [List.foldr_cons, eval_and, covered_iff, ih, List.mem_cons]
    constructor
    · rintro ⟨first, others⟩ j (same | member)
      · cases same; exact first
      · exact others j member
    · intro all
      exact ⟨all i (Or.inl rfl), fun j member => all j (Or.inr member)⟩

private theorem coveredBytes_iff (regions : List GuestMemory.Region) (base : Expr Γ (.bv 64))
    (env : Env Γ) (bound : (Eval.eval env base).toNat + 5 ≤ 2^64) :
    Eval.evalBool env ((List.range 5).foldr (fun i rest =>
      .boolAnd (covered regions (.bvBin .add 64 base (.bvLit 64 i))) rest) (.boolLit true)) = true ↔
    ∀ i < 5, ∃ p, GuestMemory.backing regions ((Eval.eval env base).toNat + i) = some p := by
  rw [coveredFold_iff]
  simp only [List.mem_range]
  constructor <;> intro h i hi
  · rw [backing_exists_iff]
    have hit := h i hi
    have indexBound : (Eval.eval env base).toNat + i < 2^64 := by omega
    have iBound : i < 2^64 := by omega
    norm_num at indexBound iBound
    simpa [Eval.eval, Eval.BvBinOp.apply, BitVec.toNat_add, BitVec.toNat_ofNat,
      Nat.mod_eq_of_lt indexBound, Nat.mod_eq_of_lt iBound] using hit
  · have hit := (backing_exists_iff regions _).mp (h i hi)
    have indexBound : (Eval.eval env base).toNat + i < 2^64 := by omega
    have iBound : i < 2^64 := by omega
    norm_num at indexBound iBound
    simpa [Eval.eval, Eval.BvBinOp.apply, BitVec.toNat_add, BitVec.toNat_ofNat,
      Nat.mod_eq_of_lt indexBound, Nat.mod_eq_of_lt iBound] using hit

private theorem eqZero_iff (env : Env Γ) (value : Expr Γ (.bv 64)) :
    Eval.evalBool env (.eqBv 64 value (.bvLit 64 0)) = true ↔ Eval.eval env value = 0 := by
  simp [Eval.evalBool, Eval.eval]

private theorem apicBacked_iff (ram : GuestPreparation.RAM) (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Eval.evalBool env (apicBacked ram memory) = true ↔
      GuestCr8.BackingValid ram (Eval.eval env memory) := by
  have apicEval : Eval.eval env (SymbolicBinding.atCPU 7 (32960 - 16496) memory) =
      GuestCr8.apicPointer (Eval.eval env memory) := by
    simp [SymbolicBinding.atCPU, SymbolicBinding.eval_word8, GuestCr8.apicPointer]
  have vapicEval : Eval.eval env (SymbolicBinding.word 7 memory
      (.bvBin .add 64 (SymbolicBinding.atCPU 7 (32960 - 16496) memory) (.bvLit 64 664))) =
      readWord 8 (Eval.eval env memory) ((GuestCr8.apicPointer (Eval.eval env memory)).toNat + 664) := by
    rw [SymbolicBinding.eval_word8_offset, apicEval]
  unfold apicBacked
  simp only [eval_or, eval_and, within_iff _ 672 (by decide), within_iff _ 5 (by decide),
    virtual_iff, eqZero_iff, apicEval, vapicEval]
  unfold GuestCr8.BackingValid
  by_cases virtual : GuestCr8.virtualInterrupts (Eval.eval env memory) = true
  · simp [virtual]
  · simp only [virtual, true_implies]
    by_cases apicNull : GuestCr8.apicPointer (Eval.eval env memory) = 0
    · simp [apicNull]
    · simp only [apicNull, false_or]
      simp only [Bool.false_eq_true, false_or, ne_eq, apicNull, not_false_eq_true, true_implies]
      constructor
      · rintro ⟨apicBound, vapicCase⟩
        refine ⟨apicBound, ?_⟩
        intro nonzero
        rcases vapicCase with isZero | ⟨bound, bytes⟩
        · exact False.elim (nonzero isZero)
        · refine ⟨bound, ?_⟩
          have expressionBound : (Eval.eval env (SymbolicBinding.word 7 memory
              (.bvBin .add 64 (SymbolicBinding.atCPU 7 (32960 - 16496) memory) (.bvLit 64 664)))).toNat + 5 ≤ 2^64 := by
            rw [vapicEval]; exact bound
          have result := (coveredBytes_iff ram.layout.regions _ env expressionBound).mp bytes
          simpa only [vapicEval] using result
      · rintro ⟨apicBound, vapicCase⟩
        refine ⟨apicBound, ?_⟩
        by_cases isZero : readWord 8 (Eval.eval env memory)
            ((GuestCr8.apicPointer (Eval.eval env memory)).toNat + 664) = 0
        · exact Or.inl isZero
        · obtain ⟨bound, bytes⟩ := vapicCase isZero
          refine Or.inr ⟨bound, ?_⟩
          have expressionBound : (Eval.eval env (SymbolicBinding.word 7 memory
              (.bvBin .add 64 (SymbolicBinding.atCPU 7 (32960 - 16496) memory) (.bvLit 64 664)))).toNat + 5 ≤ 2^64 := by
            rw [vapicEval]; exact bound
          apply (coveredBytes_iff ram.layout.regions _ env expressionBound).mpr
          simpa only [vapicEval] using bytes

end Backing

/-- Source-side conditions for the retained state and APIC correspondence. -/
def sourceValidExpr (ram : GuestPreparation.RAM) : Expr SourceData.Host .bool :=
  let hostMemory : Expr SourceData.Host (.array 64 8) := .var (slot[90])
  .boolAnd (staticValid hostMemory GuestPreparation.staticBytes)
    (.boolAnd (Fild.sourceValid.subst (SymbolicBinding.x87View hostMemory))
      (.boolAnd (GuestControl.sourceValid.subst (SymbolicBinding.controlView hostMemory))
        (.boolAnd (GuestFlags.sourceValid.subst (SymbolicBinding.flagsView hostMemory))
          (.boolAnd (apicBacked ram hostMemory) (SymbolicApic.separated ram hostMemory)))))

def sourceValid (ram : GuestPreparation.RAM) : Constraints SourceData.Host :=
  .atom (sourceValidExpr ram)

theorem sourceValid_iff [FPInterpretation] (ram : GuestPreparation.RAM) (source : Env SourceData.Host) :
    (sourceValid ram).Holds source ↔
      (∀ address value, (address, value) ∈ GuestPreparation.staticBytes →
        Env.lookup source (slot[90]) (BitVec.ofNat 64 address) = value) ∧
      Eval.evalBool (readX87Memory (Env.lookup source (slot[90]))) Fild.sourceValid = true ∧
      Eval.evalBool (GuestControl.readSource (Env.lookup source (slot[90]))) GuestControl.sourceValid = true ∧
      Eval.evalBool (GuestFlags.readSource (Env.lookup source (slot[90]))) GuestFlags.sourceValid = true ∧
      GuestCr8.BackingValid ram (Env.lookup source (slot[90])) ∧
      GuestPreparation.ApicSeparated ram (Env.lookup source (slot[90])) := by
  have apic : Eval.eval source (SymbolicApic.separated ram (.var (slot[90]))) = true ↔
      GuestPreparation.ApicSeparated ram (Env.lookup source (slot[90])) := by
    simpa [Eval.evalBool, Eval.eval] using
      (SymbolicApic.separated_iff ram (.var (slot[90])) source)
  have static := staticValid_iff (.var (slot[90])) GuestPreparation.staticBytes source
  simp only [Eval.evalBool, Eval.eval] at static
  have backing : Eval.eval source (apicBacked ram (.var (slot[90]))) = true ↔
      GuestCr8.BackingValid ram (Env.lookup source (slot[90])) := by
    simpa [Eval.evalBool, Eval.eval] using
      (apicBacked_iff ram (.var (slot[90])) source)
  simp [sourceValid, sourceValidExpr, Constraints.Holds, Eval.evalBool, Eval.eval,
    apic, backing, static, Expr.eval_subst, SymbolicBinding.eval_x87View,
    SymbolicBinding.eval_controlView, SymbolicBinding.eval_flagsView, Eval.eval]

/-- The symbolic source domain is exactly the existing FILD preparation. -/
theorem sourceValid_iff_prepared [FPInterpretation] (ram : GuestPreparation.RAM)
    (source : Env SourceData.Host) :
    (sourceValid ram).Holds source ↔
      GuestPreparation.Prepared ram (Env.lookup source (slot[90])) := by
  rw [sourceValid_iff]
  constructor
  · rintro ⟨static, x87, control, flags, backing, separated⟩
    refine ⟨static, ?_, control, ?_, separated⟩
    · simpa [sourceRead, sourceEntryWithMemory, Env.lookup] using x87
    · simpa only [GuestState.ObservationWellFormed, GuestState.entry_memory] using
        And.intro backing flags
  · rintro ⟨static, x87, control, wellFormed, separated⟩
    have x87' : Eval.evalBool (readX87Memory (Env.lookup source (slot[90]))) Fild.sourceValid = true := by
      simpa [sourceRead, sourceEntryWithMemory, Env.lookup] using x87
    have wellFormed' : GuestCr8.BackingValid ram (Env.lookup source (slot[90])) ∧
        Eval.evalBool (GuestFlags.readSource (Env.lookup source (slot[90]))) GuestFlags.sourceValid = true := by
      simpa only [GuestState.ObservationWellFormed, GuestState.entry_memory] using wellFormed
    exact ⟨static, x87', control, wellFormed'.2, wellFormed'.1, separated⟩

/-- A valid source decodes to a guest state in the exact target domain. -/
theorem observed_valid [FPInterpretation] (ram : GuestPreparation.RAM)
    (source : Env SourceData.Host) (valid : (sourceValid ram).Holds source) :
    (targetValid ram).Holds (GuestState.observe ram ⟨0, source⟩) := by
  rw [targetValid_iff]
  obtain ⟨_, x87Valid, controlValid, _, _, _⟩ := (sourceValid_iff ram source).mp valid
  simp only [GuestState.TargetValid, GuestState.observe, GuestState.observeMemory, split_pair]
  exact ⟨GuestControl.project_valid _ controlValid, GuestCr8.project_valid _,
    Fild.project_valid _ x87Valid, GuestMemory.read_representable _ _⟩

def spaces (ram : GuestPreparation.RAM) : StateSpaces :=
  ⟨SourceData.Host, GuestState.Target, sourceValid ram, targetValid ram⟩

/-- The existing full FILD correspondence, now over the compiler's state spaces. -/
def mapping (ram : GuestPreparation.RAM) : StateMapping (spaces ram) :=
  SymbolicBinding.stateMapping ram (sourceValid ram) (targetValid ram)

theorem mapping_iff [FPInterpretation] (ram : GuestPreparation.RAM)
    (source : Env SourceData.Host) (target : Env GuestState.Target) :
    (mapping ram).Relates source target ↔ GuestState.observe ram ⟨0, source⟩ = target :=
  (SymbolicBinding.stateMapping_relates_iff ram (sourceValid ram) (targetValid ram) ⟨0, source⟩ target).trans
    (GuestState.relates_iff ram ⟨0, source⟩ target)

/-- The full FILD mapping has exactly one valid target for each valid source. -/
theorem mapping_forward [FPInterpretation] (ram : GuestPreparation.RAM)
    (source : Env SourceData.Host) (valid : (spaces ram).sourceValid.Holds source) :
    ∃ target, (spaces ram).targetValid.Holds target ∧ (mapping ram).Relates source target ∧
      ∀ other, (spaces ram).targetValid.Holds other → (mapping ram).Relates source other → other = target := by
  refine ⟨GuestState.observe ram ⟨0, source⟩, observed_valid ram source valid,
    (mapping_iff ram source _).mpr rfl, ?_⟩
  intro other _ related
  exact ((mapping_iff ram source other).mp related).symm

theorem prepared_sourceValid [FPInterpretation] (ram : GuestPreparation.RAM)
    (memory : Mem 64 8) (prepared : GuestPreparation.Prepared ram memory) :
    (sourceValid ram).Holds (sourceEntryWithMemory 0 memory).env := by
  apply (sourceValid_iff_prepared ram _).mpr
  simpa [sourceEntryWithMemory, Env.lookup] using prepared

/-- Every valid guest state has a source representative in the compiler domain. -/
theorem mapping_covered [FPInterpretation] (ram : GuestPreparation.RAM)
    (target : Env GuestState.Target) (valid : (spaces ram).targetValid.Holds target) :
    ∃ source, (spaces ram).sourceValid.Holds source ∧ (mapping ram).Relates source target := by
  obtain ⟨memory, prepared, related⟩ := GuestRepresentative.coverage ram target
    ((targetValid_iff ram target).mp valid)
  refine ⟨(sourceEntryWithMemory 0 memory).env, prepared_sourceValid ram memory prepared, ?_⟩
  exact (SymbolicBinding.stateMapping_relates_iff ram (sourceValid ram) (targetValid ram)
    (sourceEntryWithMemory 0 memory) target).mpr related

/-- Sources representing the same guest observation belong to the same
quotient class, regardless of their discarded host state. -/
def sourceEquivalent [FPInterpretation] (ram : GuestPreparation.RAM)
    (left right : Env SourceData.Host) : Prop :=
  GuestState.observe ram ⟨0, left⟩ = GuestState.observe ram ⟨0, right⟩

theorem mapping_respects [FPInterpretation] (ram : GuestPreparation.RAM)
    (left right : Env SourceData.Host) (target : Env GuestState.Target)
    (same : sourceEquivalent ram left right) :
    (mapping ram).Relates left target ↔ (mapping ram).Relates right target := by
  rw [mapping_iff, mapping_iff]
  change GuestState.observe ram ⟨0, left⟩ = GuestState.observe ram ⟨0, right⟩ at same
  rw [same]

theorem mapping_backward [FPInterpretation] (ram : GuestPreparation.RAM)
    (target : Env GuestState.Target) (valid : (spaces ram).targetValid.Holds target) :
    ∃ source, (spaces ram).sourceValid.Holds source ∧ (mapping ram).Relates source target ∧
      ∀ other, (spaces ram).sourceValid.Holds other → (mapping ram).Relates other target →
        sourceEquivalent ram other source := by
  obtain ⟨source, sourceValid, related⟩ := mapping_covered ram target valid
  refine ⟨source, sourceValid, related, ?_⟩
  intro other _ otherRelated
  exact ((mapping_iff ram other target).mp otherRelated).trans
    ((mapping_iff ram source target).mp related).symm

end Fsoa.Fild.CompilerMapping
