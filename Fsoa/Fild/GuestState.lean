module

public import Fsoa.Fild.GuestRegisters
public import Fsoa.Fild.GuestDirect
public import Fsoa.Fild.GuestControl
public import Fsoa.Fild.GuestFlags
public import Fsoa.Fild.GuestCr8Binding

@[expose] public section

namespace Fsoa.Fild.GuestState
open Ayxg.QfAbv Ayxg.LTS.QfAbv

/-- The agreed guest architectural inventory: GPR/RIP, SIMD/masks,
segments/direct control registers, direction/AC/ID/rounding, arithmetic flags,
CR8, full x87, and guest RAM. No host registers, host PC, phase, or scratch. -/
abbrev Target : Ctx :=
  GuestRegisters.Target ++ (GuestDirect.Target ++ (GuestControl.Target ++
    (GuestFlags.Target ++ (GuestCr8.Target ++ (X87 ++ [⟨"mem", .array 64 8⟩])))))

namespace ObserveDetail

def hostMem : Var SourceData.Host (.array 64 8) := by
  repeat (first | exact .here | apply Var.there)

end ObserveDetail
open ObserveDetail

/-- Entry construction does not erase or synthesize guest memory bytes. -/
theorem entry_memory (input : Input) (memory : Mem 64 8) :
    Env.lookup (sourceEntryWithMemory input memory).env hostMem = memory := by
  rfl

variable [FPInterpretation]
/-- Target validity is fixed independently of any proposed rewrite or source
representative. Unrestricted register/payload bits stay unrestricted. -/
def TargetValid (ram : GuestMemory.Binding reserved) (state : Env Target) : Prop :=
  let (_, rest) := splitEnv GuestRegisters.Target state
  let (_, rest) := splitEnv GuestDirect.Target rest
  let (control, rest) := splitEnv GuestControl.Target rest
  let (_, rest) := splitEnv GuestFlags.Target rest
  let (cr8, rest) := splitEnv GuestCr8.Target rest
  let (x87, memory) := splitEnv X87 rest
  GuestControl.ValidTarget control ∧
  Eval.evalBool cr8 GuestCr8.targetValid = true ∧
  Eval.evalBool x87 Fild.targetValid = true ∧
  GuestMemory.Representable ram.layout.regions (Env.lookup memory .here)

/-- Every component observes one current concrete host-memory snapshot.
In particular the shared EFLAGS storage cannot take conflicting values in
the control and arithmetic-flag mappings. RAM is read through its backing. -/
def observeMemory (ram : GuestMemory.Binding reserved)
    (memory : Mem 64 8) : Env Target :=
  pairEnv (GuestRegisters.project (GuestRegisters.readSource memory))
    (pairEnv (GuestDirect.project (GuestDirect.readSource memory))
      (pairEnv (GuestControl.project (GuestControl.readSource memory))
        (pairEnv (GuestFlags.project (GuestFlags.readSource memory))
          (pairEnv (GuestCr8.project (GuestCr8.readSource ram memory))
            (pairEnv (project (readX87Memory memory))
              (.cons (ram.readRAM memory) .nil))))))

/-- Source control and registers are not retained by the guest observation. -/
def observe (ram : GuestMemory.Binding reserved)
    (state : Config Nat SourceData.Host) : Env Target :=
  observeMemory ram (Env.lookup state.env hostMem)

/-- The input operand initializes host RSI only. It neither changes nor adds
anything to the retained guest-state observation. -/
theorem entry_observation_operand (ram : GuestMemory.Binding reserved)
    (input other : Input) (memory : Mem 64 8) :
    observe ram (sourceEntryWithMemory input memory) =
      observe ram (sourceEntryWithMemory other memory) := by
  simp only [observe, entry_memory]

/-- The full state relation reuses the component AYXG constraints. Each source
view is decoded from the same host snapshot; RAM uses the fixed backing map. -/
def Relates (ram : GuestMemory.Binding reserved)
    (source : Config Nat SourceData.Host) (target : Env Target) : Prop :=
  let memory := Env.lookup source.env hostMem
  let (gpr, rest) := splitEnv GuestRegisters.Target target
  let (direct, rest) := splitEnv GuestDirect.Target rest
  let (control, rest) := splitEnv GuestControl.Target rest
  let (flags, rest) := splitEnv GuestFlags.Target rest
  let (cr8, rest) := splitEnv GuestCr8.Target rest
  let (x87, guestMemory) := splitEnv X87 rest
  Eval.evalBool (pairEnv (GuestRegisters.readSource memory) gpr)
    GuestRegisters.correspondence = true ∧
  Eval.evalBool (pairEnv (GuestDirect.readSource memory) direct)
    GuestDirect.correspondence = true ∧
  Eval.evalBool (pairEnv (GuestControl.readSource memory) control)
    GuestControl.correspondence = true ∧
  Eval.evalBool (pairEnv (GuestFlags.readSource memory) flags)
    GuestFlags.correspondence = true ∧
  Eval.evalBool (pairEnv (GuestCr8.readSource ram memory) cr8)
    GuestCr8.correspondence = true ∧
  Eval.evalBool (pairEnv (sourceRead source) x87) correspondence = true ∧
  ram.readRAM memory = Env.lookup guestMemory .here

/-- The operational observation is exactly the composed symbolic state relation,
not an independent interpretation of the fields. -/
theorem relates_iff (ram : GuestMemory.Binding reserved)
    (source : Config Nat SourceData.Host) (target : Env Target) :
    Relates ram source target ↔ observe ram source = target := by
  obtain ⟨gpr, rest, rfl⟩ := exists_pair (A := GuestRegisters.Target) target
  obtain ⟨direct, rest, rfl⟩ := exists_pair (A := GuestDirect.Target) rest
  obtain ⟨control, rest, rfl⟩ := exists_pair (A := GuestControl.Target) rest
  obtain ⟨flags, rest, rfl⟩ := exists_pair (A := GuestFlags.Target) rest
  obtain ⟨cr8, rest, rfl⟩ := exists_pair (A := GuestCr8.Target) rest
  obtain ⟨x87, memory, rfl⟩ := exists_pair (A := X87) rest
  cases memory with | cons memory rest =>
  cases rest
  simp only [Relates, observe, observeMemory, sourceRead, split_pair, GuestRegisters.correspondence_iff,
    GuestDirect.correspondence_iff, GuestControl.correspondence_iff,
    GuestFlags.correspondence_iff, GuestCr8.correspondence_iff,
    correspondence_iff, pair_eq_iff, hostMem, Env.lookup, Env.cons.injEq, and_true]

/-- Current-state decoding requirements, distinct from initial ABI/private
memory preparation and x87 cache consistency. Maintaining this is part of the
projection proof; it is not permission to ignore an invalid successor. -/
def ObservationWellFormed (ram : GuestMemory.Binding reserved)
    (state : Config Nat SourceData.Host) : Prop :=
  let memory := Env.lookup state.env hostMem
  GuestCr8.BackingValid ram memory ∧
    Eval.evalBool (GuestFlags.readSource memory) GuestFlags.sourceValid = true

end Fsoa.Fild.GuestState
