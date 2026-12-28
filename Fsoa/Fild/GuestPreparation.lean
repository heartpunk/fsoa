module

public import Fsoa.Fild.GuestState

@[expose] public section

namespace Fsoa.Fild.GuestPreparation
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000

/-- Exact constant bytes from the existing extracted helper fixture, including
its return address. Guest CPU fields are deliberately not in this list. -/
def staticBytes : List (Nat × BitVec 8) := [
  (0xfada54, 242),
  (0xfada55, 137),
  (0xfada56, 127),
  (0xfada57, 255),
  (0xfada58, 44),
  (0xfada59, 138),
  (0xfada5a, 127),
  (0xfada5b, 255),
  (0xfada5c, 76),
  (0xfada5d, 138),
  (0xfada5e, 127),
  (0xfada5f, 255),
  (0xfada60, 28),
  (0xfada61, 138),
  (0xfada62, 127),
  (0xfada63, 255),
  (0xfada64, 12),
  (0xfada65, 138),
  (0xfada66, 127),
  (0xfada67, 255),
  (0xfada68, 68),
  (0xfada69, 137),
  (0xfada6a, 127),
  (0xfada6b, 255),
  (0xfada6c, 74),
  (0xfada6d, 137),
  (0xfada6e, 127),
  (0xfada6f, 255),
  (0xfada70, 236),
  (0xfada71, 137),
  (0xfada72, 127),
  (0xfada73, 255),
  (0xfadacc, 52),
  (0xfadacd, 181),
  (0xfadace, 127),
  (0xfadacf, 255),
  (0xfadad0, 244),
  (0xfadad1, 181),
  (0xfadad2, 127),
  (0xfadad3, 255),
  (0xfadad4, 212),
  (0xfadad5, 181),
  (0xfadad6, 127),
  (0xfadad7, 255),
  (0xfadad8, 100),
  (0xfadad9, 181),
  (0xfadada, 127),
  (0xfadadb, 255),
  (0xfadadc, 156),
  (0xfadadd, 181),
  (0xfadade, 127),
  (0xfadadf, 255),
  (0xfadae0, 172),
  (0xfadae1, 181),
  (0xfadae2, 127),
  (0xfadae3, 255),
  (0xfadae4, 100),
  (0xfadae5, 180),
  (0xfadae6, 127),
  (0xfadae7, 255),
  (0xfadae8, 116),
  (0xfadae9, 181),
  (0xfadaea, 127),
  (0xfadaeb, 255),
  (0x20010008, 0),
  (0x20010009, 16),
  (0x2001000a, 0),
  (0x2001000b, 0),
  (0x2001000c, 0),
  (0x2001000d, 0),
  (0x2001000e, 0),
  (0x2001000f, 0),
  (0xfae230, 102),
  (0xfae231, 108),
  (0xfae232, 111),
  (0xfae233, 97),
  (0xfae234, 116),
  (0xfae235, 120),
  (0xfae236, 56),
  (0xfae237, 48),
  (0xfae238, 95),
  (0xfae239, 114),
  (0xfae23a, 111),
  (0xfae23b, 117),
  (0xfae23c, 110),
  (0xfae23d, 100),
  (0xfae23e, 95),
  (0xfae23f, 112),
  (0xfae240, 97),
  (0xfae241, 99),
  (0xfae242, 107),
  (0xfae243, 95),
  (0xfae244, 99),
  (0xfae245, 97),
  (0xfae246, 110),
  (0xfae247, 111),
  (0xfae248, 110),
  (0xfae249, 105),
  (0xfae24a, 99),
  (0xfae24b, 97),
  (0xfae24c, 108),
  (0xfae24d, 0),
  (0xfae2b0, 112),
  (0xfae2b1, 97),
  (0xfae2b2, 114),
  (0xfae2b3, 116),
  (0xfae2b4, 115),
  (0xfae2b5, 49),
  (0xfae2b6, 50),
  (0xfae2b7, 56),
  (0xfae2b8, 95),
  (0xfae2b9, 117),
  (0xfae2ba, 110),
  (0xfae2bb, 99),
  (0xfae2bc, 97),
  (0xfae2bd, 110),
  (0xfae2be, 111),
  (0xfae2bf, 110),
  (0xfae2c0, 95),
  (0xfae2c1, 110),
  (0xfae2c2, 111),
  (0xfae2c3, 114),
  (0xfae2c4, 109),
  (0xfae2c5, 97),
  (0xfae2c6, 108),
  (0xfae2c7, 0),
  (0xfae330, 112),
  (0xfae331, 97),
  (0xfae332, 114),
  (0xfae333, 116),
  (0xfae334, 115),
  (0xfae335, 54),
  (0xfae336, 52),
  (0xfae337, 95),
  (0xfae338, 117),
  (0xfae339, 110),
  (0xfae33a, 99),
  (0xfae33b, 97),
  (0xfae33c, 110),
  (0xfae33d, 111),
  (0xfae33e, 110),
  (0xfae33f, 95),
  (0xfae340, 110),
  (0xfae341, 111),
  (0xfae342, 114),
  (0xfae343, 109),
  (0xfae344, 97),
  (0xfae345, 108),
  (0xfae346, 0),
  (0xfae800, 15),
  (0xfae801, 0),
  (0xfae802, 0),
  (0xfae803, 0),
  (0xfae804, 255),
  (0xfae805, 63),
  (0xfae806, 0),
  (0xfae807, 0),
  (0xfae808, 0),
  (0xfae809, 96),
  (0xfae80a, 0),
  (0xfae80b, 0),
  (0xfae80c, 255),
  (0xfae80d, 127),
  (0xfae80e, 0),
  (0xfae80f, 0),
  (0xfae810, 63),
  (0xfae811, 0),
  (0xfae812, 0),
  (0xfae813, 0),
  (0xfae814, 0),
  (0xfae815, 0),
  (0xfae816, 0),
  (0xfae817, 0),
  (0xfae818, 0),
  (0xfae819, 1),
  (0xfae81a, 0),
  (0xfae81b, 0),
  (0xfae81c, 0),
  (0xfae81d, 0),
  (0xfae81e, 0),
  (0xfae81f, 0),
  (0xfae820, 255),
  (0xfae821, 255),
  (0xfae822, 255),
  (0xfae823, 255),
  (0xfae824, 255),
  (0xfae825, 255),
  (0xfae826, 255),
  (0xfae827, 255),
  (0xfae828, 15),
  (0xfae829, 0),
  (0xfae82a, 0),
  (0xfae82b, 0),
  (0xfae82c, 255),
  (0xfae82d, 63),
  (0xfae82e, 0),
  (0xfae82f, 0),
  (0xfae830, 0),
  (0xfae831, 96),
  (0xfae832, 0),
  (0xfae833, 0),
  (0xfae834, 255),
  (0xfae835, 127),
  (0xfae836, 0),
  (0xfae837, 0),
  (0xfae838, 52),
  (0xfae839, 0),
  (0xfae83a, 0),
  (0xfae83b, 0),
  (0xfae83c, 0),
  (0xfae83d, 0),
  (0xfae83e, 0),
  (0xfae83f, 0),
  (0xfae840, 0),
  (0xfae841, 0),
  (0xfae842, 0),
  (0xfae843, 0),
  (0xfae844, 0),
  (0xfae845, 0),
  (0xfae846, 0),
  (0xfae847, 0),
  (0xfae848, 255),
  (0xfae849, 7),
  (0xfae84a, 0),
  (0xfae84b, 0),
  (0xfae84c, 0),
  (0xfae84d, 0),
  (0xfae84e, 0),
  (0xfae84f, 0),
  (0xfae850, 15),
  (0xfae851, 0),
  (0xfae852, 0),
  (0xfae853, 0),
  (0xfae854, 255),
  (0xfae855, 63),
  (0xfae856, 0),
  (0xfae857, 0),
  (0xfae858, 0),
  (0xfae859, 96),
  (0xfae85a, 0),
  (0xfae85b, 0),
  (0xfae85c, 255),
  (0xfae85d, 127),
  (0xfae85e, 0),
  (0xfae85f, 0),
  (0xfae860, 23),
  (0xfae861, 0),
  (0xfae862, 0),
  (0xfae863, 0),
  (0xfae864, 0),
  (0xfae865, 0),
  (0xfae866, 0),
  (0xfae867, 0),
  (0xfae868, 0),
  (0xfae869, 0),
  (0xfae86a, 0),
  (0xfae86b, 0),
  (0xfae86c, 0),
  (0xfae86d, 0),
  (0xfae86e, 0),
  (0xfae86f, 0),
  (0xfae870, 255),
  (0xfae871, 255),
  (0xfae872, 255),
  (0xfae873, 255),
  (0xfae874, 255),
  (0xfae875, 0),
  (0xfae876, 0),
  (0xfae877, 0) ]

/-- Fixed host allocations. Reserving the stack does not assume confinement:
source transitions remain the original unfiltered extracted transitions. -/
def reserved (address : Nat) : Prop :=
  (cpuBase ≤ address ∧ address < cpuBase + 0x5000) ∨
  (0x20000000 ≤ address ∧ address < stackTop + 8) ∨
  (0x28 ≤ address ∧ address < 0x30) ∨
  ∃ value, (address, value) ∈ staticBytes

abbrev RAM := GuestMemory.Binding reserved

theorem reserved_below (address : Nat) (h : reserved address) :
    address < 0x30000000 := by
  rcases h with h | h | h | ⟨value, member⟩
  · dsimp [cpuBase] at h
    omega
  · dsimp [stackTop] at h
    omega
  · omega
  · have bounds : ∀ x ∈ staticBytes, x.1 < 0x30000000 := by decide
    exact bounds (address, value) member

/-- A concrete inhabitant of the actual external RAM argument. It demonstrates
satisfiability; neither this capacity nor this placement restricts the trial. -/
def exampleRAM : RAM :=
  GuestMemory.singleRegion GuestMemory.witnessRegion (by
    intro address contained occupied
    have upper := reserved_below address occupied
    have lower := contained.1
    change 0x40000000 ≤ address at lower
    omega)

/-- APIC storage is separate only when the active decoder dereferences it.
Inactive pointer values impose no restrictions. Virtual APIC bytes, if used,
are guest RAM and are checked separately by BackingValid. -/
def ApicSeparated (ram : RAM) (memory : Mem 64 8) : Prop :=
  GuestCr8.virtualInterrupts memory = false →
  GuestCr8.apicPointer memory ≠ 0 →
  ∀ address, (GuestCr8.apicPointer memory).toNat ≤ address →
    address < (GuestCr8.apicPointer memory).toNat + 672 →
    ¬ reserved address ∧
      ∀ region ∈ ram.layout.regions, ¬ region.containsHost address

variable [FPInterpretation]
/-- Initial source conditions, fixed by the harness rather than the candidate.
All source representatives satisfying them must be covered. Private scratch,
padding and erased implementation fields otherwise remain arbitrary. -/
def Prepared (ram : RAM) (memory : Mem 64 8) : Prop :=
  (∀ address value, (address, value) ∈ staticBytes →
    memory (BitVec.ofNat 64 address) = value) ∧
  Eval.evalBool (sourceRead (sourceEntryWithMemory 0 memory)) sourceValid = true ∧
  Eval.evalBool (GuestControl.readSource memory) GuestControl.sourceValid = true ∧
  GuestState.ObservationWellFormed ram (sourceEntryWithMemory 0 memory) ∧
  ApicSeparated ram memory

theorem prepared_observation_valid (ram : RAM) (memory : Mem 64 8)
    (prepared : Prepared ram memory) :
    GuestState.TargetValid ram
      (GuestState.observe ram (sourceEntryWithMemory 0 memory)) := by
  rcases prepared with ⟨_, x87, control, _, _⟩
  simp only [GuestState.TargetValid, GuestState.observe, GuestState.observeMemory, split_pair,
    GuestState.entry_memory]
  exact ⟨GuestControl.project_valid _ control, GuestCr8.project_valid _,
    project_valid _ x87, GuestMemory.read_representable _ _⟩

/-- Harness coverage, separate from Luna's transition-rewrite task. Every valid
retained state must have a prepared source representative; its validity cannot
be defined by whether such a representative has already been found. -/
def Coverage : Prop :=
  ∀ (ram : RAM) (target : Env GuestState.Target),
    GuestState.TargetValid ram target →
    ∃ memory, Prepared ram memory ∧
      GuestState.Relates ram (sourceEntryWithMemory 0 memory) target

/-- Precisely the implementation information erased by the fixed full mapping.
The operand is not mutable state; this quotient compares ABI entry memories. -/
def EntryEquivalent (ram : RAM) (left right : Mem 64 8) : Prop :=
  GuestState.observe ram (sourceEntryWithMemory 0 left) =
    GuestState.observe ram (sourceEntryWithMemory 0 right)

theorem entry_equivalence (ram : RAM) : Equivalence (EntryEquivalent ram) :=
  ⟨fun _ => rfl, fun h => h.symm, fun h k => h.trans k⟩

/-- The concrete binding is total onto the independently fixed target domain,
with exactly one source equivalence class per target. The symbolic component
relations remain the relations being certified, via relates_iff. -/
def EntryBijection (ram : RAM) : Prop :=
  (∀ memory, Prepared ram memory →
    ∃ target, GuestState.TargetValid ram target ∧
      GuestState.Relates ram (sourceEntryWithMemory 0 memory) target ∧
      ∀ other, GuestState.Relates ram (sourceEntryWithMemory 0 memory) other →
        other = target) ∧
  (∀ target, GuestState.TargetValid ram target →
    ∃ memory, Prepared ram memory ∧
      GuestState.Relates ram (sourceEntryWithMemory 0 memory) target ∧
      ∀ other, Prepared ram other →
        GuestState.Relates ram (sourceEntryWithMemory 0 other) target →
        EntryEquivalent ram other memory)

/-- Coverage is the remaining substantive premise; the fixed-domain and
uniqueness parts follow from the proved observation/constraint connection. -/
theorem entry_bijection_of_coverage (coverage : Coverage) (ram : RAM) :
    EntryBijection ram := by
  constructor
  · intro memory prepared
    refine ⟨GuestState.observe ram (sourceEntryWithMemory 0 memory),
      prepared_observation_valid ram memory prepared,
      (GuestState.relates_iff _ _ _).mpr rfl, ?_⟩
    intro other related
    exact ((GuestState.relates_iff _ _ _).mp related).symm
  · intro target valid
    obtain ⟨memory, prepared, related⟩ := coverage ram target valid
    refine ⟨memory, prepared, related, ?_⟩
    intro other _ otherRelated
    exact ((GuestState.relates_iff _ _ _).mp otherRelated).trans
      ((GuestState.relates_iff _ _ _).mp related).symm

end Fsoa.Fild.GuestPreparation
