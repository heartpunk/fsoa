module

public import Fsoa.Fild.GuestRepresentative.Data
public import Fsoa.Fild.GuestRepresentative.Bytes

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

private theorem offset_bounds (base offset size i limit : Nat)
    (inside : offset + size ≤ limit) (index : i < size) :
    base ≤ base + offset + i ∧ base + offset + i < base + limit := by
  omega

theorem readWord_ram_cpu (ram : GuestPreparation.RAM) (guest host : Mem 64 8)
    (offset n : Nat) (inside : offset + n ≤ 0x5000) :
    readWord n (ram.installRAM guest host) (cpuBase + offset) =
      readWord n host (cpuBase + offset) := by
  apply readWord_congr
  intro i bound
  apply GuestMemory.Binding.preserves_reserved
  have addressBound : cpuBase + offset + i < 2^64 := by
    dsimp [cpuBase]
    omega
  simp only [BitVec.toNat_ofNat, Nat.mod_eq_of_lt addressBound]
  exact Or.inl (offset_bounds cpuBase offset n i 0x5000 inside bound)

theorem gpr_read_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8) :
    GuestRegisters.readSource (ram.installRAM guest host) = GuestRegisters.readSource host := by
  unfold GuestRegisters.readSource
  simp (disch := decide) only [readWord_ram_cpu]

theorem direct_read_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8) :
    GuestDirect.readSource (ram.installRAM guest host) = GuestDirect.readSource host := by
  unfold GuestDirect.readSource
  simp (disch := decide) only [readWord_ram_cpu]

theorem control_read_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8) :
    GuestControl.readSource (ram.installRAM guest host) = GuestControl.readSource host := by
  unfold GuestControl.readSource
  simp (disch := decide) only [readWord_ram_cpu]

theorem flags_read_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8) :
    GuestFlags.readSource (ram.installRAM guest host) = GuestFlags.readSource host := by
  unfold GuestFlags.readSource
  simp (disch := decide) only [readWord_ram_cpu]

theorem x87_read_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8) :
    readX87Memory (ram.installRAM guest host) = readX87Memory host := by
  unfold readX87Memory
  simp (disch := decide) only [readWord_ram_cpu]

theorem cr8_read_ram (ram : GuestPreparation.RAM) (guest : Mem 64 8)
    (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestCr8.readSource ram (ram.installRAM guest (cpuImage gpr direct control flags cr8 x87)) =
      cr8Source cr8 := by
  have hf : readWord 4 (cpuImage gpr direct control flags cr8 x87) (cpuBase + 308) =
      (8 : BitVec 32) := repack4 8
  have hc : readWord 4 (cpuImage gpr direct control flags cr8 x87) (cpuBase + 13616) =
      (Env.lookup cr8 .here).extractLsb' 0 32 :=
    repack4 ((Env.lookup cr8 .here).extractLsb' 0 32)
  unfold GuestCr8.readSource GuestCr8.virtualInterrupts
  simp (disch := decide) only [readWord_ram_cpu]
  simp [hf, hc, cr8Source]

theorem static_ram (ram : GuestPreparation.RAM) (guest host : Mem 64 8)
    (address : Nat) (value : BitVec 8) (member : (address, value) ∈ GuestPreparation.staticBytes) :
    ram.installRAM guest host (BitVec.ofNat 64 address) = host (BitVec.ofNat 64 address) := by
  have reserved : GuestPreparation.reserved address := Or.inr (Or.inr (Or.inr ⟨value, member⟩))
  have bound : address < 2^64 := by
    have := GuestPreparation.reserved_below address reserved
    omega
  apply GuestMemory.Binding.preserves_reserved
  simpa only [BitVec.toNat_ofNat, Nat.mod_eq_of_lt bound] using reserved

end Fsoa.Fild.GuestRepresentative
