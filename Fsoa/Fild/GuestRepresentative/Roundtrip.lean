module

public import Fsoa.Fild.GuestRepresentative.Direct
public import Fsoa.Fild.GuestRepresentative.Controls
public import Fsoa.Fild.GuestRepresentative.Frame

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
variable [FPInterpretation]

/-- The canonical representative recovers the entire retained guest state,
including the requested RAM, for the independently fixed target domain. -/
theorem memory_roundtrip (ram : GuestPreparation.RAM) (target : Env GuestState.Target)
    (valid : GuestState.TargetValid ram target) :
    GuestState.observe ram (sourceEntryWithMemory 0 (memory ram target)) = target := by
  obtain ⟨gpr, rest, rfl⟩ := exists_pair (A := GuestRegisters.Target) target
  obtain ⟨direct, rest, rfl⟩ := exists_pair (A := GuestDirect.Target) rest
  obtain ⟨control, rest, rfl⟩ := exists_pair (A := GuestControl.Target) rest
  obtain ⟨flags, rest, rfl⟩ := exists_pair (A := GuestFlags.Target) rest
  obtain ⟨cr8, rest, rfl⟩ := exists_pair (A := GuestCr8.Target) rest
  obtain ⟨x87, guest, rfl⟩ := exists_pair (A := X87) rest
  cases guest with | cons guest rest =>
  cases rest
  simp only [GuestState.TargetValid, split_pair, Env.lookup] at valid
  rcases valid with ⟨controlValid, cr8Valid, _, ramValid⟩
  have x87Read : readX87Memory (cpuImage gpr direct control flags cr8 x87) =
      representative x87 := cpuImage_x87 gpr direct control flags cr8 x87
  have ramRead : ram.readRAM
      (ram.installRAM guest (cpuImage gpr direct control flags cr8 x87)) = guest :=
    ram.roundtrip guest _ ramValid
  simp only [memory, split_pair, Env.lookup, GuestState.observe,
    GuestState.entry_memory, GuestState.observeMemory, gpr_read_ram, direct_read_ram,
    control_read_ram, flags_read_ram, x87_read_ram, cr8_read_ram,
    cpuImage_gpr, cpuImage_direct, cpuImage_control_raw, cpuImage_flags_raw,
    controlSource_correct control controlValid, flagsSource_correct control flags controlValid,
    cr8Source_correct cr8 cr8Valid, x87Read, project_representative, ramRead]

end Fsoa.Fild.GuestRepresentative
