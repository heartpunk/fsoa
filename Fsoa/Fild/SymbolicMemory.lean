module

public import Fsoa.SymbolicRelation
public import Fsoa.Fild.GuestMemory
public import Fsoa.Fild.Binding
public import Ayxg.QfAbv.ByteMemory

@[expose] public section

namespace Fsoa.Fild.SymbolicMemory
open Ayxg.QfAbv

/-- Inclusive bounds and address may all be symbolic. For a nonempty concrete
region, an inclusive end represents an endpoint at 2^64 without overflow. -/
def containsBounds (first last address : Expr Γ (.bv 64)) : Expr Γ .bool :=
  .boolAnd (.bvUle 64 first address) (.bvUle 64 address last)

def contains (r : GuestMemory.Region) (address : Expr Γ (.bv 64)) : Expr Γ .bool :=
  containsBounds (.bvLit 64 r.guestStart) (.bvLit 64 (r.guestStart + r.size - 1)) address

/-- Symbolic guest-to-host backing translation. Every read comes from the
actual host-memory expression; unmapped bytes have the established zero encoding. -/
def readRAM (regions : List GuestMemory.Region)
    (host : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64)) : Expr Γ (.bv 8) :=
  match regions with
  | [] => .bvLit 8 0
  | r :: rest =>
    .ite (contains r address)
      (.select 64 8 host (.bvBin .add 64 (.bvLit 64 r.hostStart)
        (.bvBin .sub 64 address (.bvLit 64 r.guestStart))))
      (readRAM rest host address)

/-- One address-parametric AYXG RAM clause. The logical address is not state. -/
def ramClause (regions : List GuestMemory.Region)
    (host guest : Expr Γ (.array 64 8)) :
    Expr (⟨"address", .bv 64⟩ :: Γ) .bool :=
    .eqBv 8 (.select 64 8 (guest.weaken ⟨"address", .bv 64⟩) (.var .here))
      (readRAM regions (host.weaken ⟨"address", .bv 64⟩) (.var .here))

/-- The RAM correspondence is a finite family of ordinary AYXG expressions.
No address-space-sized family is materialized. -/
def ramConstraints (regions : List GuestMemory.Region)
    (host guest : Expr Γ (.array 64 8)) : Constraints Γ :=
  .forallBv "address" 64 (.atom (ramClause regions host guest))

/-- Ask the existing correspondence about an arbitrary symbolic address. -/
def ramAt (regions : List GuestMemory.Region) (host guest : Expr Γ (.array 64 8))
    (address : Expr Γ (.bv 64)) : Expr Γ .bool :=
  Constraints.instantiateBv (ramClause regions host guest) address

variable [FPInterpretation]

theorem ramAt_sound (regions : List GuestMemory.Region)
    (host guest : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64)) (env : Env Γ)
    (h : (ramConstraints regions host guest).Holds env) :
    Eval.evalBool env (ramAt regions host guest address) = true :=
  Constraints.instantiateBv_sound (ramClause regions host guest) address env h

/-- A symbolic address is inside symbolic inclusive bounds exactly when both
unsigned comparisons hold. The query can be used for alias conditions. -/
theorem eval_containsBounds (first last address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.evalBool env (containsBounds first last address) = true ↔
      (Eval.eval env first).toNat ≤ (Eval.eval env address).toNat ∧
      (Eval.eval env address).toNat ≤ (Eval.eval env last).toNat := by
  simp [containsBounds, Eval.evalBool, Eval.eval, BitVec.ule, Bool.and_eq_true,
    decide_eq_true_eq]

theorem eval_contains (r : GuestMemory.Region) (address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.evalBool env (contains r address) = true ↔
      r.containsGuest (Eval.eval env address).toNat := by
  have lo : r.guestStart < 2^64 := by have := r.nonempty; have := r.guestBound; omega
  have hi : r.guestStart + r.size - 1 < 2^64 := by have := r.nonempty; have := r.guestBound; omega
  simp only [contains, containsBounds, Eval.evalBool, Eval.eval, BitVec.ule, Bool.and_eq_true,
    decide_eq_true_eq, BitVec.toNat_ofNat]
  rw [Nat.mod_eq_of_lt lo, Nat.mod_eq_of_lt hi]
  unfold GuestMemory.Region.containsGuest
  have := r.nonempty
  omega

theorem eval_readRAM (regions : List GuestMemory.Region)
    (host : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.eval env (readRAM regions host address) =
      GuestMemory.read regions (Eval.eval env host) (Eval.eval env address) := by
  induction regions with
  | nil => rfl
  | cons r rest ih =>
    by_cases inside : r.containsGuest (Eval.eval env address).toNat
    · have cond := (eval_contains r address env).mpr inside
      have sub : Eval.eval env address - BitVec.ofNat 64 r.guestStart =
          BitVec.ofNat 64 ((Eval.eval env address).toNat - r.guestStart) := by
        have lower := inside.1
        have bound : r.guestStart < 2^64 := by
          have := r.nonempty; have := r.guestBound; omega
        simpa using BitVec.ofNat_sub_ofNat_of_le
          (Eval.eval env address).toNat r.guestStart bound lower
      simp only [readRAM, Eval.eval, show Eval.eval env (contains r address) = true from cond,
        ite_true, Eval.BvBinOp.apply, sub]
      simp [GuestMemory.read, GuestMemory.backing, inside, BitVec.ofNat_add, Eval.memLoad]
    · have cond : Eval.eval env (contains r address) = false := by
        cases h : Eval.eval env (contains r address)
        · rfl
        · exact False.elim (inside ((eval_contains r address env).mp h))
      simp only [readRAM, Eval.eval, cond, Bool.false_eq_true, ite_false]
      rw [ih]
      simp [GuestMemory.read, GuestMemory.backing, inside]

/-- The specialized query compares the guest byte with the selected host
backing read, or the existing zero encoding if the address is unmapped. -/
theorem ramAt_iff (regions : List GuestMemory.Region)
    (host guest : Expr Γ (.array 64 8)) (address : Expr Γ (.bv 64)) (env : Env Γ) :
    Eval.evalBool env (ramAt regions host guest address) = true ↔
      (Eval.eval env guest) (Eval.eval env address) =
        GuestMemory.read regions (Eval.eval env host) (Eval.eval env address) := by
  unfold ramAt
  rw [Constraints.eval_instantiateBv]
  simp [ramClause, Eval.evalBool, Eval.eval, Eval.memLoad, eval_readRAM, Expr.eval_weaken, lookup_cons_here]

/-- The indexed AYXG family states exactly the whole-RAM correspondence. -/
theorem ramConstraints_iff (regions : List GuestMemory.Region)
    (host guest : Expr Γ (.array 64 8)) (env : Env Γ) :
    (ramConstraints regions host guest).Holds env ↔
      Eval.eval env guest = GuestMemory.read regions (Eval.eval env host) := by
  constructor
  · intro h
    apply Mem.ext
    intro address
    have h' := h address
    simpa [ramConstraints, ramClause, Constraints.Holds, Eval.evalBool, Eval.eval, Eval.memLoad,
      eval_readRAM, Expr.eval_weaken, lookup_cons_here] using h'
  · intro h address
    simp [ramClause, Constraints.Holds, Eval.evalBool, Eval.eval, Eval.memLoad,
      eval_readRAM, Expr.eval_weaken, h]

end Fsoa.Fild.SymbolicMemory
