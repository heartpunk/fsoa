module

public import Fsoa.Fild.Binding

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

theorem env_ext : {Γ : Ctx} → (a b : Env Γ) →
    (∀ (sort : TermSort) (v : Var Γ sort), Env.lookup a v = Env.lookup b v) → a = b
  | [], .nil, .nil, _ => rfl
  | d :: _, .cons av tailA, .cons bv tailB, h => by
      have hv := h d.sort .here
      have ht := env_ext tailA tailB (fun sort v => h sort (.there v))
      cases hv
      cases ht
      rfl

theorem repack2 (x : BitVec 16) :
    readWord 2 (Mem.ofFn fun a => x.extractLsb' (8*a.toNat) 8) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

theorem repack4 (x : BitVec 32) :
    readWord 4 (Mem.ofFn fun a => x.extractLsb' (8*a.toNat) 8) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

theorem repack8 (x : BitVec 64) :
    readWord 8 (Mem.ofFn fun a => x.extractLsb' (8*a.toNat) 8) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

theorem repack64 (x : BitVec 512) :
    readWord 64 (Mem.ofFn fun a => x.extractLsb' (8*a.toNat) 8) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

theorem fold_agree (xs : List α) (f g : β → α → β)
    (same : ∀ x ∈ xs, ∀ acc, f acc x = g acc x) (initial : β) :
    xs.foldl f initial = xs.foldl g initial := by
  induction xs generalizing initial with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.foldl_cons]
    rw [same x (by simp) initial]
    apply ih
    intro y member acc
    exact same y (by simp [member]) acc

theorem readWord_congr (n address : Nat) (left right : Mem 64 8)
    (same : ∀ i < n, left (BitVec.ofNat 64 (address+i)) =
      right (BitVec.ofNat 64 (address+i))) :
    readWord n left address = readWord n right address := by
  unfold readWord
  apply fold_agree
  intro i member acc
  rw [same i (List.mem_range.mp member)]

end Fsoa.Fild.GuestRepresentative
