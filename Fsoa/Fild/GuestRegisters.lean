module

public import Fsoa.Slot
public import Fsoa.Mapping
public import Fsoa.Fild.Binding

@[expose] public section

namespace Fsoa.Fild.GuestRegisters
open Ayxg.QfAbv

/-- Guest GPR/RIP component, not the complete guest architectural schema.
QEMU CPUArchState.regs has 32 entries in the preserved x86-64 build;
the existing AMD64 model names the first 16. Guest eip therefore starts at 256.
These are CPU-object offsets, never host-register identities. -/
def offsets : List Nat := [0, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 256]

abbrev Source : Ctx :=
  [⟨"regs[0]", .bv 64⟩,
   ⟨"regs[1]", .bv 64⟩,
   ⟨"regs[2]", .bv 64⟩,
   ⟨"regs[3]", .bv 64⟩,
   ⟨"regs[4]", .bv 64⟩,
   ⟨"regs[5]", .bv 64⟩,
   ⟨"regs[6]", .bv 64⟩,
   ⟨"regs[7]", .bv 64⟩,
   ⟨"regs[8]", .bv 64⟩,
   ⟨"regs[9]", .bv 64⟩,
   ⟨"regs[10]", .bv 64⟩,
   ⟨"regs[11]", .bv 64⟩,
   ⟨"regs[12]", .bv 64⟩,
   ⟨"regs[13]", .bv 64⟩,
   ⟨"regs[14]", .bv 64⟩,
   ⟨"regs[15]", .bv 64⟩,
   ⟨"eip", .bv 64⟩]

abbrev Target : Ctx :=
  [⟨"rax", .bv 64⟩,
   ⟨"rcx", .bv 64⟩,
   ⟨"rdx", .bv 64⟩,
   ⟨"rbx", .bv 64⟩,
   ⟨"rsp", .bv 64⟩,
   ⟨"rbp", .bv 64⟩,
   ⟨"rsi", .bv 64⟩,
   ⟨"rdi", .bv 64⟩,
   ⟨"r8", .bv 64⟩,
   ⟨"r9", .bv 64⟩,
   ⟨"r10", .bv 64⟩,
   ⟨"r11", .bv 64⟩,
   ⟨"r12", .bv 64⟩,
   ⟨"r13", .bv 64⟩,
   ⟨"r14", .bv 64⟩,
   ⟨"r15", .bv 64⟩,
   ⟨"rip", .bv 64⟩]

/-- The actual state correspondence: each guest register keeps its exact bits. -/
def correspondence : Expr (Source ++ Target) .bool :=
  [.eqBv 64 (.var (slot[0])) (.var (slot[17])),
   .eqBv 64 (.var (slot[1])) (.var (slot[18])),
   .eqBv 64 (.var (slot[2])) (.var (slot[19])),
   .eqBv 64 (.var (slot[3])) (.var (slot[20])),
   .eqBv 64 (.var (slot[4])) (.var (slot[21])),
   .eqBv 64 (.var (slot[5])) (.var (slot[22])),
   .eqBv 64 (.var (slot[6])) (.var (slot[23])),
   .eqBv 64 (.var (slot[7])) (.var (slot[24])),
   .eqBv 64 (.var (slot[8])) (.var (slot[25])),
   .eqBv 64 (.var (slot[9])) (.var (slot[26])),
   .eqBv 64 (.var (slot[10])) (.var (slot[27])),
   .eqBv 64 (.var (slot[11])) (.var (slot[28])),
   .eqBv 64 (.var (slot[12])) (.var (slot[29])),
   .eqBv 64 (.var (slot[13])) (.var (slot[30])),
   .eqBv 64 (.var (slot[14])) (.var (slot[31])),
   .eqBv 64 (.var (slot[15])) (.var (slot[32])),
   .eqBv 64 (.var (slot[16])) (.var (slot[33]))].foldr .boolAnd (.boolLit true)

def project (s : Env Source) : Env Target :=
  env![Env.lookup s (slot[0]),
      Env.lookup s (slot[1]),
      Env.lookup s (slot[2]),
      Env.lookup s (slot[3]),
      Env.lookup s (slot[4]),
      Env.lookup s (slot[5]),
      Env.lookup s (slot[6]),
      Env.lookup s (slot[7]),
      Env.lookup s (slot[8]),
      Env.lookup s (slot[9]),
      Env.lookup s (slot[10]),
      Env.lookup s (slot[11]),
      Env.lookup s (slot[12]),
      Env.lookup s (slot[13]),
      Env.lookup s (slot[14]),
      Env.lookup s (slot[15]),
      Env.lookup s (slot[16])]

variable [FPInterpretation]
theorem correspondence_iff (s : Env Source) (t : Env Target) :
    Eval.evalBool (pairEnv s t) correspondence = true ↔ project s = t := by
  match s with
  | env![a, b, c, d, e, f, g, h, i, j,
      k, l, m, n, o, p, q] =>
    cases t with | cons a' t =>
    cases t with | cons b' t =>
    cases t with | cons c' t =>
    cases t with | cons d' t =>
    cases t with | cons e' t =>
    cases t with | cons f' t =>
    cases t with | cons g' t =>
    cases t with | cons h' t =>
    cases t with | cons i' t =>
    cases t with | cons j' t =>
    cases t with | cons k' t =>
    cases t with | cons l' t =>
    cases t with | cons m' t =>
    cases t with | cons n' t =>
    cases t with | cons o' t =>
    cases t with | cons p' t =>
    cases t with | cons q' t =>
    cases t
    simp [correspondence, project, pairEnv, Eval.evalBool, Eval.eval, Env.lookup]

/-- Read guest slots from the CPU object in current host memory. -/
def readSource (memory : Mem 64 8) : Env Source :=
  env![Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 0),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 8),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 16),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 24),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 32),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 40),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 48),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 56),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 64),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 72),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 80),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 88),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 96),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 104),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 112),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 120),
      Fsoa.Fild.readWord 8 memory (Fsoa.Fild.cpuBase + 256)]

/-- Install exactly this component into the existing CPU object. -/
def encodedWords (state : Env Source) : List (Nat × BitVec 64) := [
    (0, Env.lookup state (slot[0])),
    (8, Env.lookup state (slot[1])),
    (16, Env.lookup state (slot[2])),
    (24, Env.lookup state (slot[3])),
    (32, Env.lookup state (slot[4])),
    (40, Env.lookup state (slot[5])),
    (48, Env.lookup state (slot[6])),
    (56, Env.lookup state (slot[7])),
    (64, Env.lookup state (slot[8])),
    (72, Env.lookup state (slot[9])),
    (80, Env.lookup state (slot[10])),
    (88, Env.lookup state (slot[11])),
    (96, Env.lookup state (slot[12])),
    (104, Env.lookup state (slot[13])),
    (112, Env.lookup state (slot[14])),
    (120, Env.lookup state (slot[15])),
    (256, Env.lookup state (slot[16]))]

def installSource (state : Env Source) (memory : Mem 64 8) : Mem 64 8 :=
  (encodedWords state).foldl (fun memory word =>
    (List.range 8).foldl (fun memory i =>
      Eval.memStore memory (BitVec.ofNat 64 (Fsoa.Fild.cpuBase + word.1 + i))
        (BitVec.ofNat 8 (word.2.toNat / 2^(8*i)))) memory) memory

omit [FPInterpretation] in
private theorem fold_preserves (xs : List α) (step : Mem 64 8 → α → Mem 64 8)
    (address : BitVec 64) (preserves : ∀ m x, x ∈ xs → step m x address = m address)
    (memory : Mem 64 8) : xs.foldl step memory address = memory address := by
  induction xs generalizing memory with
  | nil => rfl
  | cons x xs ih =>
    have tail : ∀ m y, y ∈ xs → step m y address = m address := by
      intro m y member
      exact preserves m y (by simp [member])
    rw [List.foldl_cons, ih tail]
    exact preserves memory x (by simp)

omit [FPInterpretation] in
/-- Installation has no writes beyond the exact bytes of its encoded words. -/
theorem installSource_frame (state : Env Source) (memory : Mem 64 8)
    (address : BitVec 64)
    (outside : ∀ word ∈ encodedWords state, ∀ i ∈ List.range 8,
      address ≠ BitVec.ofNat 64 (Fsoa.Fild.cpuBase + word.1 + i)) :
    installSource state memory address = memory address := by
  unfold installSource
  apply fold_preserves
  intro m word member
  apply fold_preserves
  intro bytes i index
  simp [Eval.memStore, outside word member i index]

end Fsoa.Fild.GuestRegisters
