module

public import Fsoa.Slot
public import Fsoa.Fild.Binding
public import Fsoa.Fild.GuestCr8
public import Fsoa.Fild.GuestMemory

@[expose] public section

namespace Fsoa.Fild.GuestCr8
open Ayxg.QfAbv

/-- Offsets from the QEMU 11.1.2 x86-64 layout: X86CPU.env=16496,
X86CPU.apic_state=32960; APICCommonState.tpr=454, vapic_paddr=664.
VAPICState.tpr is its first byte. -/
def apicPointer (host : Mem 64 8) : BitVec 64 :=
  readWord 8 host (cpuBase + (32960 - 16496))

def virtualInterrupts (host : Mem 64 8) : Bool :=
  (readWord 4 host (cpuBase + 308) &&& 8) != 0

/-- Concrete readback follows only the active representation. Absent APIC
and virtual-interrupt branches do not dereference APIC/virtual-APIC storage. -/
def readSource (ram : GuestMemory.Binding reserved) (host : Mem 64 8) : Env Source :=
  let flags := readWord 4 host (cpuBase + 308)
  let ctl := readWord 4 host (cpuBase + 13616)
  if virtualInterrupts host then
    env![flags,
        ctl,
        false,
        false,
        0,
        0]
  else
    let apic := apicPointer host
    if apic == 0 then
      env![flags,
          ctl,
          false,
          false,
          0,
          0]
    else
      let vapic := readWord 8 host (apic.toNat + 664)
      if vapic == 0 then
        env![flags,
            ctl,
            true,
            false,
            host (BitVec.ofNat 64 (apic.toNat + 454)),
            0]
      else
        env![flags,
            ctl,
            true,
            true,
            0,
            ram.readRAM host vapic]

/-- The TCG APIC representation must be backed when its branch is active.
Physical guest RAM is represented by the SAME external binding used for the
retained guest memory. Missing backing is not silently interpreted as zero.
All five bytes read by QEMU's VAPIC synchronization are required to exist. -/
def BackingValid (ram : GuestMemory.Binding reserved) (host : Mem 64 8) : Prop :=
  virtualInterrupts host = false → apicPointer host ≠ 0 →
    (apicPointer host).toNat + 672 ≤ 2^64 ∧
    let vapic := readWord 8 host ((apicPointer host).toNat + 664)
    vapic ≠ 0 → vapic.toNat + 5 ≤ 2^64 ∧
      ∀ i < 5, ∃ backing,
        GuestMemory.backing ram.layout.regions (vapic.toNat + i) = some backing

end Fsoa.Fild.GuestCr8
