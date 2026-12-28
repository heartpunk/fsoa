module

public import Fsoa.Fild.GuestRepresentative.Bytes

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv
variable [FPInterpretation]

/-- Replace a byte interval by little-endian bytes of a word. -/
def wordOverlay (base bytes : Nat) (value : BitVec width) (rest : Mem 64 8) : Mem 64 8 :=
  Mem.ofFn fun address =>
    if base ≤ address.toNat ∧ address.toNat < base + bytes then
      value.extractLsb' (8 * (address.toNat - base)) 8
    else rest address

/-- Reading the written interval needs no reasoning about the underlying memory. -/
theorem readWord_overlay_same (base bytes : Nat) (value : BitVec width)
    (rest : Mem 64 8) (fits : base + bytes ≤ 2^64) :
    readWord bytes (wordOverlay base bytes value rest) base =
      readWord bytes (Mem.ofFn fun a => value.extractLsb' (8 * a.toNat) 8) 0 := by
  unfold readWord
  apply fold_agree
  intro i member acc
  have hi : i < bytes := List.mem_range.mp member
  have hb : base + i < 2^64 := by omega
  have hsmall : i < 2^64 := by omega
  have inside : base ≤ base + i ∧ base + i < base + bytes := by omega
  simp only [wordOverlay, Mem.read_ofFn, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hb,
    Nat.zero_add, Nat.mod_eq_of_lt hsmall, if_pos inside, Nat.add_sub_cancel_left]

/-- Disjoint writes preserve an entire read, proved once for arbitrary intervals. -/
theorem readWord_overlay_disjoint (base bytes address count : Nat)
    (value : BitVec width) (rest : Mem 64 8)
    (fits : address + count ≤ 2^64)
    (separate : base + bytes ≤ address ∨ address + count ≤ base) :
    readWord count (wordOverlay base bytes value rest) address =
      readWord count rest address := by
  apply readWord_congr
  intro i hi
  have hb : address + i < 2^64 := by omega
  have outside : ¬ (base ≤ address + i ∧ address + i < base + bytes) := by omega
  simp only [wordOverlay, Mem.read_ofFn, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hb, if_neg outside]

end Fsoa.Fild.GuestRepresentative
