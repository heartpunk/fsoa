module

public import Ayxg.QfAbv.Subst

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv
variable [FPInterpretation]

omit [FPInterpretation] in
private theorem memEqual_true (a b : Mem iw vw) : Eval.memEqual a b = true ↔ a = b := by
  simp only [Eval.memEqual, List.all_eq_true, List.mem_range, beq_iff_eq]
  constructor
  · intro h
    apply Mem.ext
    intro i
    have hi := h i.toNat i.isLt
    simpa using hi
  · intro h
    subst b
    simp

/-- Equality of represented values, including bit-exact FP values and whole
arrays. This is not IEEE numerical equality. -/
def valueEq : {s : TermSort} → Expr Γ s → Expr Γ s → Expr Γ .bool
  | .bool, a, b => .eqBool a b
  | .bv w, a, b => .eqBv w a b
  | .array iw vw, a, b => .eqArray iw vw a b
  | .fp f, a, b => .eqFp f a b
  | .roundingMode, a, b => .eqRoundingMode a b

theorem valueEq_true (a b : Expr Γ s) (env : Env Γ) :
    Eval.evalBool env (valueEq a b) = true ↔ Eval.eval env a = Eval.eval env b := by
  cases s <;> simp [valueEq, Eval.evalBool, Eval.eval, memEqual_true]

/-- A symbolic comparison of every retained slot, not a sample of its state. -/
def viewEq : {Δ : Ctx} → Subst Δ Γ → Subst Δ Γ → Expr Γ .bool
  | [], _, _ => .boolLit true
  | _ :: _, a, b => .boolAnd (valueEq (a .here) (b .here))
      (viewEq (fun v => a (.there v)) (fun v => b (.there v)))

theorem viewEq_true (a b : Subst Δ Γ) (env : Env Γ) :
    Eval.evalBool env (viewEq a b) = true ↔ Subst.eval a env = Subst.eval b env := by
  induction Δ with
  | nil => simp [viewEq, Eval.evalBool, Eval.eval, Subst.eval]
  | cons d ds ih =>
    simp only [viewEq, Eval.evalBool, Eval.eval, Bool.and_eq_true]
    rw [show Eval.eval env (valueEq (a .here) (b .here)) = true ↔
      Eval.eval env (a .here) = Eval.eval env (b .here) from valueEq_true _ _ _]
    rw [show Eval.eval env (viewEq (fun v => a (.there v)) (fun v => b (.there v))) = true ↔
      Subst.eval (fun v => a (.there v)) env = Subst.eval (fun v => b (.there v)) env from ih _ _]
    simp only [Subst.eval, Env.cons.injEq]

end Fsoa.Compiler
