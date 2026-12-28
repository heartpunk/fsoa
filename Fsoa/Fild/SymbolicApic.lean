module

public import Fsoa.Fild.SymbolicBinding

@[expose] public section

namespace Fsoa.Fild.SymbolicApic
open Ayxg.QfAbv

/-- The reserved source ranges already used by the FILD preparation contract. -/
def intervals (ram : GuestPreparation.RAM) : List (Nat × Nat) :=
  [(cpuBase, cpuBase + 0x5000), (0x20000000, stackTop + 8), (0x28, 0x30)] ++
    GuestPreparation.staticBytes.map (fun entry => (entry.1, entry.1 + 1)) ++
    ram.layout.regions.map (fun region => (region.hostStart, region.hostStart + region.size))

/-- Compare non-wrapping half-open intervals using an extra address bit. -/
def disjoint (pointer : Expr Γ (.bv 64)) (lo hi : Nat) : Expr Γ .bool :=
  let start := Expr.zeroExt 64 1 pointer
  let finish := Expr.bvBin .add 65 start (.bvLit 65 672)
  .boolOr (.bvUle 65 finish (.bvLit 65 lo)) (.bvUle 65 (.bvLit 65 hi) start)

def allDisjoint (pointer : Expr Γ (.bv 64)) : List (Nat × Nat) → Expr Γ .bool
  | [] => .boolLit true
  | (lo, hi) :: rest => .boolAnd (disjoint pointer lo hi) (allDisjoint pointer rest)

/-- The existing APIC separation fact, as an inspectable AYXG expression. -/
def separated (ram : GuestPreparation.RAM) (memory : Expr Γ (.array 64 8)) : Expr Γ .bool :=
  let flags := SymbolicBinding.atCPU 3 308 memory
  let virtual := Expr.boolNot (.eqBv 32 (.bvBin .and 32 flags (.bvLit 32 8)) (.bvLit 32 0))
  let pointer := SymbolicBinding.atCPU 7 (32960 - 16496) memory
  .boolOr virtual (.boolOr (.eqBv 64 pointer (.bvLit 64 0)) (allDisjoint pointer (intervals ram)))

variable [FPInterpretation]

omit [FPInterpretation] in
private theorem disjoint_nat (start lo hi : Nat) (nonempty : lo < hi) :
    (start + 672 ≤ lo ∨ hi ≤ start) ↔
      ∀ address, start ≤ address → address < start + 672 → ¬ (lo ≤ address ∧ address < hi) := by
  constructor
  · intro separate address lower upper overlap
    omega
  · intro separate
    by_contra overlap
    have lower : start ≤ max start lo := Nat.le_max_left _ _
    have regionLower : lo ≤ max start lo := Nat.le_max_right _ _
    have upper : max start lo < start + 672 := by omega
    have regionUpper : max start lo < hi := by omega
    exact separate (max start lo) lower upper ⟨regionLower, regionUpper⟩

omit [FPInterpretation] in
private theorem interval_bounds (ram : GuestPreparation.RAM) (lo hi : Nat)
    (member : (lo, hi) ∈ intervals ram) : lo < hi ∧ hi < 2^65 := by
  simp only [intervals, List.mem_append] at member
  rcases member with (base | static) | backing
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at base
    rcases base with same | same | same <;> cases same <;> norm_num [cpuBase, stackTop]
  · obtain ⟨⟨address, value⟩, present, same⟩ := List.mem_map.mp static
    cases same
    have bound := GuestPreparation.reserved_below address
      (Or.inr (Or.inr (Or.inr ⟨value, present⟩)))
    constructor <;> omega
  · obtain ⟨region, present, same⟩ := List.mem_map.mp backing
    cases same
    have nonempty := region.nonempty
    have bound := region.hostBound
    constructor <;> omega

omit [FPInterpretation] in
private theorem forbidden_iff (ram : GuestPreparation.RAM) (address : Nat) :
    (GuestPreparation.reserved address ∨
      ∃ region ∈ ram.layout.regions, region.containsHost address) ↔
    ∃ lo hi, (lo, hi) ∈ intervals ram ∧ lo ≤ address ∧ address < hi := by
  constructor
  · intro forbidden
    rcases forbidden with reserved | ⟨region, present, inside⟩
    · rcases reserved with cpu | stack | low | ⟨value, present⟩
      · exact ⟨cpuBase, cpuBase + 0x5000, by simp [intervals], cpu⟩
      · exact ⟨0x20000000, stackTop + 8, by simp [intervals], stack⟩
      · exact ⟨0x28, 0x30, by simp [intervals], low⟩
      · refine ⟨address, address + 1, ?_, by omega, by omega⟩
        simp only [intervals, List.mem_append]
        exact Or.inl (Or.inr (List.mem_map.mpr ⟨(address, value), present, rfl⟩))
    · refine ⟨region.hostStart, region.hostStart + region.size, ?_, inside⟩
      simp only [intervals, List.mem_append]
      exact Or.inr (List.mem_map.mpr ⟨region, present, rfl⟩)
  · rintro ⟨lo, hi, member, lower, upper⟩
    simp only [intervals, List.mem_append] at member
    rcases member with (base | static) | backing
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at base
      rcases base with same | same | same <;> cases same
      · exact Or.inl (Or.inl ⟨lower, upper⟩)
      · exact Or.inl (Or.inr (Or.inl ⟨lower, upper⟩))
      · exact Or.inl (Or.inr (Or.inr (Or.inl ⟨lower, upper⟩)))
    · obtain ⟨⟨point, value⟩, present, same⟩ := List.mem_map.mp static
      cases same
      have eq : address = point := by omega
      exact Or.inl (Or.inr (Or.inr (Or.inr ⟨value, eq ▸ present⟩)))
    · obtain ⟨region, present, same⟩ := List.mem_map.mp backing
      cases same
      exact Or.inr ⟨region, present, lower, upper⟩

theorem eval_disjoint (pointer : Expr Γ (.bv 64)) (lo hi : Nat) (env : Env Γ)
    (loBound : lo < 2^65) (hiBound : hi < 2^65) :
    Eval.evalBool env (disjoint pointer lo hi) = true ↔
      (Eval.eval env pointer).toNat + 672 ≤ lo ∨ hi ≤ (Eval.eval env pointer).toNat := by
  have bound := (Eval.eval env pointer).isLt
  have wideBound : (Eval.eval env pointer).toNat < 2^65 := by omega
  have sumBound : (Eval.eval env pointer).toNat + 672 < 2^65 := by omega
  norm_num at wideBound sumBound loBound hiBound
  simp [disjoint, Eval.evalBool, Eval.eval, Eval.BvBinOp.apply, BitVec.ule,
    BitVec.toNat_add, BitVec.toNat_setWidth, BitVec.toNat_ofNat,
    Nat.mod_eq_of_lt wideBound, Nat.mod_eq_of_lt sumBound,
    Nat.mod_eq_of_lt loBound, Nat.mod_eq_of_lt hiBound]

private theorem eval_all (pointer : Expr Γ (.bv 64)) (ranges : List (Nat × Nat)) (env : Env Γ)
    (bounds : ∀ lo hi, (lo, hi) ∈ ranges → lo < hi ∧ hi < 2^65) :
    Eval.evalBool env (allDisjoint pointer ranges) = true ↔
      ∀ lo hi, (lo, hi) ∈ ranges →
        (Eval.eval env pointer).toNat + 672 ≤ lo ∨ hi ≤ (Eval.eval env pointer).toNat := by
  induction ranges with
  | nil => simp [allDisjoint, Eval.evalBool, Eval.eval]
  | cons range rest ih =>
      rcases range with ⟨lo, hi⟩
      have head := bounds lo hi (by simp)
      have tail : ∀ a b, (a, b) ∈ rest → a < b ∧ b < 2^65 := by
        intro a b member
        exact bounds a b (by simp [member])
      have loBound : lo < 2^65 := by omega
      simp only [allDisjoint, Eval.evalBool, Eval.eval, Bool.and_eq_true]
      rw [show Eval.eval env (disjoint pointer lo hi) = true ↔ _ from
        eval_disjoint pointer lo hi env loBound head.2]
      rw [show Eval.eval env (allDisjoint pointer rest) = true ↔ _ from ih tail]
      constructor
      · rintro ⟨first, others⟩ a b member
        rcases List.mem_cons.mp member with same | member
        · cases same
          exact first
        · exact others a b member
      · intro all
        exact ⟨all lo hi (by simp), fun a b member => all a b (by simp [member])⟩

omit [FPInterpretation] in
private theorem intervals_characterize (ram : GuestPreparation.RAM) (pointer : Nat) :
    (∀ lo hi, (lo, hi) ∈ intervals ram → pointer + 672 ≤ lo ∨ hi ≤ pointer) ↔
    ∀ address, pointer ≤ address → address < pointer + 672 →
      ¬ GuestPreparation.reserved address ∧
        ∀ region ∈ ram.layout.regions, ¬ region.containsHost address := by
  constructor
  · intro separated address lower upper
    have noForbidden : ¬ (GuestPreparation.reserved address ∨
        ∃ region ∈ ram.layout.regions, region.containsHost address) := by
      intro forbidden
      obtain ⟨lo, hi, member, inside⟩ := (forbidden_iff ram address).mp forbidden
      exact (disjoint_nat pointer lo hi (interval_bounds ram lo hi member).1).mp
        (separated lo hi member) address lower upper inside
    refine ⟨fun reserved => noForbidden (Or.inl reserved), ?_⟩
    intro region present inside
    exact noForbidden (Or.inr ⟨region, present, inside⟩)
  · intro separated lo hi member
    apply (disjoint_nat pointer lo hi (interval_bounds ram lo hi member).1).mpr
    intro address lower upper inside
    have noForbidden := separated address lower upper
    have forbidden := (forbidden_iff ram address).mpr ⟨lo, hi, member, inside⟩
    rcases forbidden with reserved | ⟨region, present, contains⟩
    · exact noForbidden.1 reserved
    · exact noForbidden.2 region present contains

/-- The symbolic condition is exactly the existing preparation condition. -/
theorem separated_iff (ram : GuestPreparation.RAM) (memory : Expr Γ (.array 64 8)) (env : Env Γ) :
    Eval.evalBool env (separated ram memory) = true ↔
      GuestPreparation.ApicSeparated ram (Eval.eval env memory) := by
  let flags := SymbolicBinding.atCPU 3 308 memory
  let virtual := Expr.boolNot (.eqBv 32 (.bvBin .and 32 flags (.bvLit 32 8)) (.bvLit 32 0))
  let pointer := SymbolicBinding.atCPU 7 (32960 - 16496) memory
  have orTrue (a b : Expr Γ .bool) :
      Eval.evalBool env (.boolOr a b) = true ↔
        Eval.evalBool env a = true ∨ Eval.evalBool env b = true := by
    simp [Eval.evalBool, Eval.eval]
  have virtualEval : Eval.evalBool env virtual = true ↔
      GuestCr8.virtualInterrupts (Eval.eval env memory) = true := by
    simp [virtual, flags, SymbolicBinding.atCPU, SymbolicBinding.eval_word4,
      GuestCr8.virtualInterrupts, Eval.evalBool, Eval.eval, Eval.BvBinOp.apply]
  have pointerEval : Eval.eval env pointer = GuestCr8.apicPointer (Eval.eval env memory) := by
    simpa [pointer, SymbolicBinding.atCPU, GuestCr8.apicPointer] using
      SymbolicBinding.eval_word8 memory env (cpuBase + (32960 - 16496))
  have zeroEval : Eval.evalBool env (.eqBv 64 pointer (.bvLit 64 0)) = true ↔
      GuestCr8.apicPointer (Eval.eval env memory) = 0 := by
    simp [Eval.evalBool, Eval.eval, pointerEval]
  have all := eval_all pointer (intervals ram) env (interval_bounds ram)
  rw [pointerEval, intervals_characterize] at all
  change Eval.evalBool env (.boolOr virtual
    (.boolOr (.eqBv 64 pointer (.bvLit 64 0)) (allDisjoint pointer (intervals ram)))) = true ↔ _
  rw [orTrue, orTrue, virtualEval, zeroEval, all]
  unfold GuestPreparation.ApicSeparated
  constructor
  · intro alternatives inactive nonzero
    rcases alternatives with active | zero | separated
    · rw [inactive] at active
      cases active
    · exact False.elim (nonzero zero)
    · exact separated
  · intro separated
    cases active : GuestCr8.virtualInterrupts (Eval.eval env memory) with
    | true => exact Or.inl rfl
    | false =>
        by_cases zero : GuestCr8.apicPointer (Eval.eval env memory) = 0
        · exact Or.inr (Or.inl zero)
        · exact Or.inr (Or.inr (separated active zero))

end Fsoa.Fild.SymbolicApic
