module

public import Fsoa.Fild.GuestRepresentative.Data

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

private theorem maps_agree {α β : Type} (f g : α → β) (xs : List α)
    (equal : xs.map f = xs.map g) : ∀ x ∈ xs, f x = g x := by
  induction xs with
  | nil => simp
  | cons a rest ih =>
    simp only [List.map_cons, List.cons.injEq] at equal
    intro x member
    rcases List.mem_cons.mp member with rfl | member
    · exact equal.1
    · exact ih equal.2 x member

/-- The representative preserves the fixture's exact code/table/return bytes.
This is independent of every requested guest field. -/
theorem cpuImage_static (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87)
    (address : Nat) (value : BitVec 8)
    (member : (address, value) ∈ GuestPreparation.staticBytes) :
    cpuImage gpr direct control flags cr8 x87 (BitVec.ofNat 64 address) = value := by
  have checked :
      GuestPreparation.staticBytes.map
        (fun cell => cpuImage gpr direct control flags cr8 x87 (BitVec.ofNat 64 cell.1)) =
      GuestPreparation.staticBytes.map Prod.snd := by rfl
  exact maps_agree _ _ _ checked (address, value) member

end Fsoa.Fild.GuestRepresentative
