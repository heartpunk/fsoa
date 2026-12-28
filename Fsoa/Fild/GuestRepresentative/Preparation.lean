module

public import Fsoa.Fild.GuestRepresentative.Static
public import Fsoa.Fild.GuestRepresentative.Roundtrip

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

private theorem controlSource_valid (control : Env GuestControl.Target)
    (valid : GuestControl.ValidTarget control) :
    Eval.evalBool (controlSource control) GuestControl.sourceValid = true := by
  match control with
  | env![d, ac, id, rounding] =>
    have direction : d = 1 ∨ d = 0xffffffffffffffff := valid.1
    change ((d.extractLsb' 0 32 == (1 : BitVec 32)) ||
      (d.extractLsb' 0 32 == (0xffffffff : BitVec 32))) = true
    rcases direction with rfl | rfl
    · exact Bool.true_or _
    · exact Bool.or_true _

private theorem flagsSource_valid (control : Env GuestControl.Target)
    (flags : Env GuestFlags.Target) :
    Eval.evalBool (flagsSource control flags) GuestFlags.sourceValid = true := by
  rfl

/-- Every valid target has a representative satisfying the fixed source-entry
conditions. Canonical source choices witness coverage; they do not restrict
which source representatives the transition contract must handle. -/
theorem memory_prepared (ram : GuestPreparation.RAM) (target : Env GuestState.Target)
    (valid : GuestState.TargetValid ram target) :
    GuestPreparation.Prepared ram (memory ram target) := by
  obtain ⟨gpr, rest, rfl⟩ := exists_pair (A := GuestRegisters.Target) target
  obtain ⟨direct, rest, rfl⟩ := exists_pair (A := GuestDirect.Target) rest
  obtain ⟨control, rest, rfl⟩ := exists_pair (A := GuestControl.Target) rest
  obtain ⟨flags, rest, rfl⟩ := exists_pair (A := GuestFlags.Target) rest
  obtain ⟨cr8, rest, rfl⟩ := exists_pair (A := GuestCr8.Target) rest
  obtain ⟨x87, guest, rfl⟩ := exists_pair (A := X87) rest
  cases guest with | cons guest rest =>
  cases rest
  simp only [GuestState.TargetValid, split_pair, Env.lookup] at valid
  rcases valid with ⟨controlValid, _, x87Valid, _⟩
  simp only [memory, split_pair, Env.lookup]
  let image := cpuImage gpr direct control flags cr8 x87
  have x87Read : readX87Memory image = representative x87 :=
    cpuImage_x87 gpr direct control flags cr8 x87
  have hf : readWord 4 image (cpuBase + 308) = (8 : BitVec 32) := repack4 8
  have virtual : GuestCr8.virtualInterrupts (ram.installRAM guest image) = true := by
    unfold GuestCr8.virtualInterrupts
    rw [readWord_ram_cpu ram guest image 308 4 (by omega), hf]
    rfl
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · intro address value member
    rw [static_ram ram guest image address value member]
    exact cpuImage_static gpr direct control flags cr8 x87 address value member
  · change Eval.evalBool (readX87Memory (ram.installRAM guest image)) sourceValid = true
    rw [x87_read_ram, x87Read]
    exact representative_valid x87 x87Valid
  · rw [control_read_ram, cpuImage_control_raw]
    exact controlSource_valid control controlValid
  · change GuestCr8.BackingValid ram (ram.installRAM guest image) ∧ _
    constructor
    · intro notVirtual
      simp only [virtual, Bool.true_eq_false] at notVirtual
    · change Eval.evalBool (GuestFlags.readSource (ram.installRAM guest image))
        GuestFlags.sourceValid = true
      rw [flags_read_ram, cpuImage_flags_raw]
      exact flagsSource_valid control flags
  · intro notVirtual
    change GuestCr8.virtualInterrupts (ram.installRAM guest image) = false at notVirtual
    exact Bool.noConfusion (virtual.symm.trans notVirtual)

/-- No implementation-selected admission condition: coverage is over the fixed
full guest-state domain and every well-formed external RAM binding. -/
theorem coverage : GuestPreparation.Coverage := by
  intro ram target valid
  exact ⟨memory ram target, memory_prepared ram target valid,
    (GuestState.relates_iff _ _ _).mpr (memory_roundtrip ram target valid)⟩

theorem entry_bijection (ram : GuestPreparation.RAM) :
    GuestPreparation.EntryBijection ram :=
  GuestPreparation.entry_bijection_of_coverage coverage ram

end Fsoa.Fild.GuestRepresentative
