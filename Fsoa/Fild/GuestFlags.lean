module

public import Fsoa.Slot
public import Fsoa.Fild.Binding
public import Fsoa.EnvProduct

@[expose] public section

namespace Fsoa.Fild.GuestFlags
open Ayxg.QfAbv

/- State-representation decoder translated from QEMU 11.1.2
   target/i386/tcg/cc_helper.c and cc_helper_template.h.inc.
   cc_helper.c: Copyright (c) 2003 Fabrice Bellard
   cc_helper_template.h.inc: Copyright (c) 2008 Fabrice Bellard
   QEMU originals: LGPL-2.1-or-later. Translated into Lean on 2026-11-13.
   See THIRD-PARTY.md and LICENSES/LGPL-2.1-or-later.txt.
   This decodes QEMU's stored lazy flags; it is not an instruction model. -/
abbrev Source : Ctx :=
  [⟨"eflags", .bv 64⟩, ⟨"cc_dst", .bv 64⟩, ⟨"cc_src", .bv 64⟩,
   ⟨"cc_src2", .bv 64⟩, ⟨"cc_op", .bv 32⟩]
abbrev Target : Ctx :=
  [⟨"rflags_CF", .bv 1⟩, ⟨"rflags_ZF", .bv 1⟩,
   ⟨"rflags_SF", .bv 1⟩, ⟨"rflags_OF", .bv 1⟩,
   ⟨"rflags_PF", .bv 1⟩, ⟨"rflags_AF", .bv 1⟩]

namespace DecodeDetail

abbrev E (Γ : Ctx) := Expr Γ (.bv 64)
def lit (n : Nat) : E Γ := .bvLit 64 n
def bin (op : BvBinOp) (a b : E Γ) : E Γ := .bvBin op 64 a b
def flag (p : Expr Γ .bool) (n : Nat) : E Γ := .ite p (lit n) (lit 0)
def eq (a b : E Γ) : Expr Γ .bool := .eqBv 64 a b
def invert (a : E Γ) : E Γ := bin .xor a (lit (2^64-1))
def majorityInv (a b c : E Γ) : E Γ :=
  bin .or (bin .and (invert a) (bin .or b c)) (bin .and b c)
def shiftSign (width : Nat) (a : E Γ) : E Γ :=
  if width ≤ 12 then bin .shl a (lit (12-width))
  else bin .lshr a (lit (width-12))
def carryFlags (width : Nat) (carry : E Γ) : E Γ :=
  bin .add
    (bin .and (bin .or (bin .shl carry (lit 1))
      (bin .lshr carry (lit (width-1)))) (lit 17))
    (bin .and (bin .add (shiftSign width carry) (lit 1024)) (lit 2048))

def psz (width : Nat) (dst : E Γ) : E Γ :=
  let parity := (List.range 8).foldl (fun p i =>
    bin .xor p (bin .and (bin .lshr dst (lit i)) (lit 1))) (lit 0)
  let narrowed := bin .and dst (lit (2^width-1))
  bin .add (flag (eq parity (lit 0)) 4)
    (bin .add (flag (eq narrowed (lit 0)) 64)
      (flag (.boolNot (eq (bin .and narrowed (lit (2^(width-1)))) (lit 0))) 128))

def family (kind width : Nat) (dst src src2 : E Γ) : E Γ :=
  let mask := lit (2^width-1)
  let d := bin .and dst mask
  let a := bin .and src mask
  let b := bin .and src2 mask
  let trunc := fun x => bin .and x mask
  let cout := fun x => carryFlags width (trunc x)
  let aco := match kind with
    | 0 => flag (.boolNot (eq src (lit 0))) 2049
    | 1 => cout (majorityInv d a (trunc (bin .sub d a)))
    | 2 => cout (majorityInv d a (trunc (bin .sub (bin .sub d a) b)))
    | 3 => cout (majorityInv (trunc (bin .add d a)) a d)
    | 4 => cout (majorityInv (trunc (bin .add (bin .add d a) b)) a d)
    | 5 => lit 0
    | 6 => bin .add a (bin .add (bin .and (bin .xor d (bin .sub d (lit 1))) (lit 16))
        (flag (eq d (lit (2^(width-1)))) 2048))
    | 7 => bin .add a (bin .add (bin .and (bin .xor d (bin .add d (lit 1))) (lit 16))
        (flag (eq d (lit (2^(width-1)-1))) 2048))
    | 8 => bin .add (bin .and (bin .lshr a (lit (width-1))) (lit 1))
        (bin .and (shiftSign width (bin .xor a d)) (lit 2048))
    | 9 => bin .add (bin .and a (lit 1))
        (bin .and (shiftSign width (bin .xor a d)) (lit 2048))
    | 10 => flag (eq a (lit 0)) 1
    | _ => flag (.boolNot (eq a (lit 0))) 1
  bin .add aco (psz width dst)

end DecodeDetail
open DecodeDetail

/-- Only the six retained arithmetic-flag slices are the interface of this
expression; it is not a complete EFLAGS/DF decoder. -/
def decoded {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  let dst : E (Source ++ tail) := .var (slot[1])
  let src : E (Source ++ tail) := .var (slot[2])
  let src2 : E (Source ++ tail) := .var (slot[3])
  let op : Expr (Source ++ tail) (.bv 32) := .var (slot[4])
  let select := fun n value rest => Expr.ite (.eqBv 32 op (.bvLit 32 n)) value rest
  let special := select 0 src
    (select 1 (bin .or (bin .and src (lit (2^64-2))) dst)
      (select 2 (bin .or (bin .and src (lit (2^64-1-2048))) (bin .mul src2 (lit 2048)))
        (select 3 (bin .or (bin .or (bin .and src (lit (2^64-1-2049))) dst)
          (bin .mul src2 (lit 2048)))
          (select 55 (flag (eq dst (lit 0)) 64)
            (select 59 (bin .xor (bin .and dst (lit 209)) (lit 68)) (lit 0))))))
  let lazyFlags := (List.range 48).foldr (fun i rest =>
    select (4+i) (family (i/4) (8*2^(i%4)) dst src src2) rest) special
  bin .or (.var .here) lazyFlags

/-- Excludes translator-only/unused enum sentinels, not alternate flag representations. -/
def sourceValid : Expr Source .bool :=
  let op := Expr.var (slot[4])
  .boolOr (.bvUlt 32 op (.bvLit 32 52))
    (.boolOr (.eqBv 32 op (.bvLit 32 55)) (.eqBv 32 op (.bvLit 32 59)))

def readSource (host : Mem 64 8) : Env Source :=
  env![readWord 8 host (cpuBase+264),
      readWord 8 host (cpuBase+272),
      readWord 8 host (cpuBase+280),
      readWord 8 host (cpuBase+288),
      readWord 4 host (cpuBase+296)]

def flagBit (position : Nat) (bound : position < 64) : Expr Source (.bv 1) :=
  by simpa only [ExtractSpec.width, Nat.sub_self, Nat.zero_add, List.append_nil] using
    (Expr.extract ⟨position, position, bound, Nat.le_refl _⟩ (decoded (tail := [])))

def correspondence : Expr (Source ++ Target) .bool :=
  [.eqBv 1 ((flagBit 0 (by decide)).rename leftVar) (.var (slot[5])),
   .eqBv 1 ((flagBit 6 (by decide)).rename leftVar) (.var (slot[6])),
   .eqBv 1 ((flagBit 7 (by decide)).rename leftVar) (.var (slot[7])),
   .eqBv 1 ((flagBit 11 (by decide)).rename leftVar) (.var (slot[8])),
   .eqBv 1 ((flagBit 2 (by decide)).rename leftVar) (.var (slot[9])),
   .eqBv 1 ((flagBit 4 (by decide)).rename leftVar) (.var (slot[10]))].foldr .boolAnd (.boolLit true)

variable [FPInterpretation]
def project (source : Env Source) : Env Target :=
  env![Eval.eval source (flagBit 0 (by decide)),
      Eval.eval source (flagBit 6 (by decide)),
      Eval.eval source (flagBit 7 (by decide)),
      Eval.eval source (flagBit 11 (by decide)),
      Eval.eval source (flagBit 2 (by decide)),
      Eval.eval source (flagBit 4 (by decide))]

theorem correspondence_iff (source : Env Source) (target : Env Target) :
    Eval.evalBool (pairEnv source target) correspondence = true ↔
      project source = target := by
  simp only [correspondence, List.foldr, Eval.evalBool, Eval.eval, eval_left]
  match source with
  | env![flags, dst, src, src2, op] =>
    match target with
    | env![cf, zf, sf, ovf, pf, af] =>
      simp [pairEnv, Env.lookup, project]

/-- The canonical CC_OP_EFLAGS representation preserves the supplied flag word.
This is a state-representation lemma, not an instruction-transition model. -/
theorem decoded_eflags (eflags saved : BitVec 64) :
    Eval.eval (env![eflags,
        (0 : BitVec 64),
        saved,
        (0 : BitVec 64),
        (0 : BitVec 32)])
      (decoded (tail := [])) = eflags ||| saved := by
  simp [decoded, List.range_succ, bin, lit, Eval.eval,
    Eval.BvBinOp.apply, lookup_cons_here, lookup_cons_there]

theorem project_eflags (eflags saved : BitVec 64) :
    project (env![eflags,
        (0 : BitVec 64),
        saved,
        (0 : BitVec 64),
        (0 : BitVec 32)]) =
      (env![(eflags ||| saved).extractLsb' 0 1,
          (eflags ||| saved).extractLsb' 6 1,
          (eflags ||| saved).extractLsb' 7 1,
          (eflags ||| saved).extractLsb' 11 1,
          (eflags ||| saved).extractLsb' 2 1,
          (eflags ||| saved).extractLsb' 4 1]) := by
  let state : Env Source := env![eflags,
      0,
      saved,
      0,
      0]
  change ((env![(Eval.eval state (decoded (tail := []))).extractLsb' 0 1,
      (Eval.eval state (decoded (tail := []))).extractLsb' 6 1,
      (Eval.eval state (decoded (tail := []))).extractLsb' 7 1,
      (Eval.eval state (decoded (tail := []))).extractLsb' 11 1,
      (Eval.eval state (decoded (tail := []))).extractLsb' 2 1,
      (Eval.eval state (decoded (tail := []))).extractLsb' 4 1]) : Env Target) = _
  rw [decoded_eflags]


end Fsoa.Fild.GuestFlags
