module

public import Fsoa.Mapping

@[expose] public section

namespace Fsoa.Fild.GuestMemory
open Ayxg.QfAbv

/-- A guest RAM range and its concrete host backing for this helper invocation.
This does not describe a guest address-translation instruction or a guest load. -/
structure Region where
  guestStart : Nat
  hostStart : Nat
  size : Nat
  nonempty : 0 < size
  guestBound : guestStart + size ≤ 2^64
  hostBound : hostStart + size ≤ 2^64

def Region.containsGuest (r : Region) (a : Nat) : Prop :=
  r.guestStart ≤ a ∧ a < r.guestStart + r.size

def Region.containsHost (r : Region) (a : Nat) : Prop :=
  r.hostStart ≤ a ∧ a < r.hostStart + r.size

instance (r : Region) (a : Nat) : Decidable (r.containsGuest a) :=
  inferInstanceAs (Decidable (_ ∧ _))

/-- Both address spaces are partitioned into disjoint ranges. The caller fixes
which host addresses are occupied by the CPU object, stack, code, and tables;
RAM backing cannot overlap them. Layout is an external parameter, not state. -/
structure Layout (reserved : Nat → Prop) where
  regions : List Region
  guestDisjoint : regions.Pairwise (fun a b =>
    a.guestStart + a.size ≤ b.guestStart ∨
    b.guestStart + b.size ≤ a.guestStart)
  hostDisjoint : regions.Pairwise (fun a b =>
    a.hostStart + a.size ≤ b.hostStart ∨
    b.hostStart + b.size ≤ a.hostStart)
  avoidsReserved : ∀ r ∈ regions, ∀ a, r.containsHost a → ¬ reserved a

def backing (regions : List Region) (guest : Nat) : Option Nat :=
  match regions with
  | [] => none
  | r :: rest =>
    if r.containsGuest guest then some (r.hostStart + (guest - r.guestStart))
    else backing rest guest

/-- Read the backing bytes from the ACTUAL host memory being observed.
Zero outside the layout is a representation convention, not permission for
unmapped guest loads to return zero. Guest loads are outside this trial. -/
def read (regions : List Region) (host : Mem 64 8) : Mem 64 8 := Mem.ofFn fun address =>
  match backing regions address.toNat with
  | none => 0
  | some address => host (BitVec.ofNat 64 address)

/-- Exact target-domain constraint: the array represents this layout only.
All bytes within its regions remain arbitrary. -/
def Representable (regions : List Region) (guest : Mem 64 8) : Prop :=
  ∀ address, backing regions address.toNat = none → guest address = 0

theorem read_representable (regions : List Region) (host : Mem 64 8) :
    Representable regions (read regions host) := by
  intro address absent
  simp [read, absent]

/-- Installing RAM writes backing bytes, leaving all other host bytes intact.
The initial host memory supplies the CPU object and the helper's private data. -/
def install (regions : List Region) (guest host : Mem 64 8) : Mem 64 8 :=
  Mem.ofFn fun address =>
    let region := regions.find? (fun r =>
      decide (r.hostStart ≤ address.toNat ∧ address.toNat < r.hostStart + r.size))
    match region with
    | none => host address
    | some r => guest (BitVec.ofNat 64 (r.guestStart + (address.toNat - r.hostStart)))

/-- Operationally valid RAM argument. The fixed harness supplies reserved. -/
structure Binding (reserved : Nat → Prop) where
  layout : Layout reserved
  nonempty : layout.regions ≠ []
  roundtrip : ∀ guest host, Representable layout.regions guest →
    read layout.regions (install layout.regions guest host) = guest
  frame : ∀ guest host address,
    (∀ r ∈ layout.regions, ¬ r.containsHost address.toNat) →
    install layout.regions guest host address = host address

namespace Binding

def readRAM (b : Binding reserved) (host : Mem 64 8) : Mem 64 8 :=
  read b.layout.regions host

def installRAM (b : Binding reserved) (guest host : Mem 64 8) : Mem 64 8 :=
  install b.layout.regions guest host

theorem preserves_reserved (b : Binding reserved) (guest host : Mem 64 8)
    (address : BitVec 64) (h : reserved address.toNat) :
    b.installRAM guest host address = host address := by
  apply b.frame
  intro r hr member
  exact b.layout.avoidsReserved r hr address.toNat member h

end Binding

theorem install_frame (regions : List Region) (guest host : Mem 64 8)
    (address : BitVec 64)
    (outside : ∀ r ∈ regions, ¬ r.containsHost address.toNat) :
    install regions guest host address = host address := by
  have absent : regions.find? (fun r => decide
      (r.hostStart ≤ address.toNat ∧ address.toNat < r.hostStart + r.size)) = none := by
    induction regions with
    | nil => rfl
    | cons r rest ih =>
      have hr := outside r (by simp)
      have ht : ∀ r ∈ rest, ¬ r.containsHost address.toNat := by
        intro r h
        exact outside r (by simp [h])
      simp only [List.find?_cons]
      have no : ¬ (r.hostStart ≤ address.toNat ∧
          address.toNat < r.hostStart + r.size) := hr
      simp only [no, decide_false]
      exact ih ht
  unfold install
  rw [Mem.read_ofFn, absent]

theorem singleton_roundtrip (r : Region) (guest host : Mem 64 8)
    (represented : Representable [r] guest) :
    read [r] (install [r] guest host) = guest := by
  apply Mem.ext
  intro address
  by_cases inside : r.containsGuest address.toNat
  · have range := inside
    unfold Region.containsGuest at range
    have bound : r.hostStart + (address.toNat - r.guestStart) < 2^64 := by
      have := r.hostBound
      omega
    have hostInside : r.hostStart ≤ r.hostStart + (address.toNat - r.guestStart) ∧
        r.hostStart + (address.toNat - r.guestStart) < r.hostStart + r.size := by omega
    have inverse : r.guestStart +
        (r.hostStart + (address.toNat - r.guestStart) - r.hostStart) = address.toNat := by omega
    have modulus : (r.hostStart + (address.toNat - r.guestStart)) % 18446744073709551616 =
        r.hostStart + (address.toNat - r.guestStart) := Nat.mod_eq_of_lt bound
    have inverseGuest : r.guestStart + (address.toNat - r.guestStart) = address.toNat := by omega
    simp [read, backing, inside, install, BitVec.toNat_ofNat,
      modulus, hostInside, inverseGuest]
  · have zero := represented address (by simp [backing, inside])
    simp [read, backing, inside, zero]

/-- Nonempty bounded regions avoiding the fixed reserved storage give usable
bindings, without choosing a capacity for the eventual trial. -/
def singleRegion (r : Region)
    (avoids : ∀ a, r.containsHost a → ¬ reserved a) : Binding reserved where
  layout := {
    regions := [r]
    guestDisjoint := by simp
    hostDisjoint := by simp
    avoidsReserved := by
      intro r' member a contained
      have eq : r' = r := by simpa using member
      subst r'
      exact avoids a contained }
  nonempty := by simp
  roundtrip := singleton_roundtrip r
  frame := install_frame [r]

theorem zero_representable (regions : List Region) :
    Representable regions (Mem.ofFn fun _ => 0) := by
  intro address _
  rfl

/-- Observation depends only on bytes selected by the backing relation. -/
theorem read_congr (regions : List Region) (a b : Mem 64 8)
    (agree : ∀ (guest : BitVec 64) (host : Nat), backing regions guest.toNat = some host →
      a (BitVec.ofNat 64 host) = b (BitVec.ofNat 64 host)) :
    read regions a = read regions b := by
  apply Mem.ext
  intro address
  unfold read
  simp only [Mem.read_ofFn]
  cases h : backing regions address.toNat with
  | none => rfl
  | some host => exact agree address host h

/-- A concrete satisfiability witness, NOT the trial's selected RAM capacity.
The reserved low range contains the current helper's CPU object, tables, and
stack. The complete harness must fix its actual reserved set at integration. -/
def witnessRegion : Region where
  guestStart := 4096
  hostStart := 0x40000000
  size := 4096
  nonempty := by decide
  guestBound := by decide
  hostBound := by decide

def witnessBinding : Binding (fun address => address < 0x30000000) :=
  singleRegion witnessRegion (by
    intro address contained reserved
    dsimp [Region.containsHost, witnessRegion] at contained
    omega)

end Fsoa.Fild.GuestMemory
