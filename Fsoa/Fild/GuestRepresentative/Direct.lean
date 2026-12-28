module

public import Fsoa.Fild.GuestRepresentative.Data
public import Fsoa.Fild.GuestRepresentative.Bytes
public import Fsoa.Fild.Baseline

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

theorem cpuImage_gpr (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestRegisters.project
      (GuestRegisters.readSource (cpuImage gpr direct control flags cr8 x87)) = gpr := by
  match gpr with
  | env![x0, x1, x2, x3, x4, x5, x6, x7, x8, x9,
      x10, x11, x12, x13, x14, x15, x16] =>
    simp (disch := (simp only [cpuBase]; omega)) only [GuestRegisters.project,
      GuestRegisters.readSource, Env.lookup, cpuImage, readWord_overlay_disjoint,
      readWord_overlay_same, repack8]
    rfl

theorem cpuImage_direct (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestDirect.project
      (GuestDirect.readSource (cpuImage gpr direct control flags cr8 x87)) = direct := by
  match direct with
  | env![x0, x1, x2, x3, x4, x5, x6, x7, x8, x9,
      x10, x11, x12, x13, x14, x15, x16, x17, x18, x19,
      x20, x21, x22, x23, x24, x25, x26, x27, x28, x29,
      x30, x31, x32, x33, x34, x35, x36, x37, x38, x39,
      x40, x41, x42, x43, x44, x45, x46, x47, x48, x49,
      x50, x51] =>
    simp (disch := (simp only [cpuBase]; omega)) only [GuestDirect.project,
      GuestDirect.readSource, Env.lookup, cpuImage, readWord_overlay_disjoint,
      readWord_overlay_same, repack2, repack8, repack64]
    rfl

theorem cpuImage_x87 (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    sourceRead (sourceEntryWithMemory 0 (cpuImage gpr direct control flags cr8 x87)) =
      representative x87 := by
  change readX87Memory (cpuImage gpr direct control flags cr8 x87) = representative x87
  have unchanged : readX87Memory (cpuImage gpr direct control flags cr8 x87) =
      readX87Memory (initialMemory (representative x87)) := by
    simp (disch := (simp only [cpuBase]; omega)) only
      [readX87Memory, cpuImage, readWord_overlay_disjoint]
  exact unchanged.trans (initialMemory_readback (representative x87))

end Fsoa.Fild.GuestRepresentative
