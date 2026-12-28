module

public import Fsoa.Slot
public import Fsoa.Fild.Binding

@[expose] public section

namespace Fsoa.Fild.GuestControl
open Ayxg.QfAbv

abbrev Source : Ctx :=
  [⟨"eflags", .bv 64⟩, ⟨"df", .bv 32⟩, ⟨"mxcsr", .bv 32⟩]
abbrev Target : Ctx :=
  [⟨"d", .bv 64⟩, ⟨"ac", .bv 64⟩, ⟨"id", .bv 64⟩, ⟨"sseround", .bv 64⟩]

/-- Both QEMU df and VEX d encode the direction increment as +1 or -1. -/
def direction {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  .signExt 32 32 (.var (slot[1]))

def alignmentCheck {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  .zeroExt 1 63 (.extract ⟨18, 18, by decide, by decide⟩ (.var .here))

def identification {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  .zeroExt 1 63 (.extract ⟨21, 21, by decide, by decide⟩ (.var .here))

def rounding {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  .zeroExt 2 62 (.extract ⟨14, 13, by decide, by decide⟩
    (.var (slot[2])))

def sourceValid : Expr Source .bool :=
  .boolOr (.eqBv 32 (.var (slot[1])) (.bvLit 32 1))
    (.eqBv 32 (.var (slot[1])) (.bvLit 32 0xffffffff))

def correspondence : Expr (Source ++ Target) .bool :=
  [.eqBv 64 direction (.var (slot[3])),
   .eqBv 64 alignmentCheck (.var (slot[4])),
   .eqBv 64 identification (.var (slot[5])),
   .eqBv 64 rounding (.var (slot[6]))].foldr
    .boolAnd (.boolLit true)

variable [FPInterpretation]
def project (s : Env Source) : Env Target :=
  env![Eval.eval s (direction (tail := [])),
      Eval.eval s (alignmentCheck (tail := [])),
      Eval.eval s (identification (tail := [])),
      Eval.eval s (rounding (tail := []))]

def readSource (host : Mem 64 8) : Env Source :=
  env![readWord 8 host (cpuBase + 264),
      readWord 4 host (cpuBase + 300),
      readWord 4 host (cpuBase + 944)]

theorem correspondence_iff (s : Env Source) (t : Env Target) :
    Eval.evalBool (pairEnv s t) correspondence = true ↔ project s = t := by
  match s with
  | env![flags, df, mxcsr] =>
    match t with
    | env![d, ac, id, rounding] =>
      simp [correspondence, project, direction, alignmentCheck, identification,
        GuestControl.rounding, pairEnv, Eval.evalBool, Eval.eval, Env.lookup]

/-- The fixed target encodings, independent of a selected source representative. -/
def ValidTarget (state : Env Target) : Prop :=
  let direction := Env.lookup state .here
  let ac := Env.lookup state (slot[1])
  let id := Env.lookup state (slot[2])
  let rounding := Env.lookup state (slot[3])
  (direction = 1 ∨ direction = -1) ∧
  ac.toNat < 2 ∧ id.toNat < 2 ∧ rounding.toNat < 4

/-- The existing fixed guest-control domain, expressed in AYXG. -/
def targetValid : Expr Target .bool :=
  let d : Expr Target (.bv 64) := .var .here
  let ac : Expr Target (.bv 64) := .var (slot[1])
  let id : Expr Target (.bv 64) := .var (slot[2])
  let round : Expr Target (.bv 64) := .var (slot[3])
  .boolAnd (.boolOr (.eqBv 64 d (.bvLit 64 1))
      (.eqBv 64 d (.bvLit 64 (2^64 - 1))))
    (.boolAnd (.bvUlt 64 ac (.bvLit 64 2))
      (.boolAnd (.bvUlt 64 id (.bvLit 64 2))
        (.bvUlt 64 round (.bvLit 64 4))))

theorem targetValid_iff (state : Env Target) :
    Eval.evalBool state targetValid = true ↔ ValidTarget state := by
  match state with
  | env![d, ac, id, round] =>
    simp [targetValid, ValidTarget, Eval.evalBool, Eval.eval, BitVec.ult]
    intro _ _ _
    rfl

theorem project_valid (state : Env Source)
    (valid : Eval.evalBool state sourceValid = true) :
    ValidTarget (project state) := by
  match state with
  | env![flags, df, mxcsr] =>
    simp [sourceValid, Eval.evalBool, Eval.eval, Env.lookup] at valid
    simp [ValidTarget, project, direction, alignmentCheck, identification,
      rounding, Eval.eval, lookup_cons_here, lookup_cons_there]
    have ha := (flags.extractLsb' 18 1).isLt
    have hi := (flags.extractLsb' 21 1).isLt
    have hr := (mxcsr.extractLsb' 13 2).isLt
    rcases valid with rfl | rfl <;> simp_all [Nat.shiftRight_eq_div_pow] <;> omega

end Fsoa.Fild.GuestControl
