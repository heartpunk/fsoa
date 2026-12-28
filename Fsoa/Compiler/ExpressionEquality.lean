module

public import Ayxg.QfAbv.Ast

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv

namespace ExpressionEquality

def varEq : {Γ : Ctx} → {s : TermSort} → (a b : Var Γ s) → Decidable (a = b)
  | _, _, .here, .here => isTrue rfl
  | _, _, .here, .there _ => isFalse (by intro h; cases h)
  | _, _, .there _, .here => isFalse (by intro h; cases h)
  | _, _, .there a, .there b =>
    match varEq a b with
    | isTrue h => isTrue (congrArg Var.there h)
    | isFalse h => isFalse (by intro eq; cases eq; exact h rfl)

end ExpressionEquality
open ExpressionEquality

instance : DecidableEq (Var Γ s) := varEq

deriving instance DecidableEq for ExtractSpec

mutual

/-- Proof-producing syntactic matching, including parallel local bindings.
A syntactic miss does not establish semantic inequality. -/
def matchExpr {s t : TermSort} (expr : Expr Γ s) (other : Expr Γ t) :
    Option (PLift (HEq expr other)) :=
  match expr with
  | .var a => match other with
    | .var b => by
      if hs : s = t then
        subst t
        exact if h : a = b then some ⟨by cases h; rfl⟩ else none
      else exact none
    | _ => none
  | .boolLit b => match other with
    | .boolLit b2 => by
      if h : b = b2 then
        subst b2
        exact some ⟨HEq.rfl⟩
      else exact none
    | _ => none
  | .bvLit w n => match other with
    | .bvLit w2 n2 => by
      if h : w = w2 then
        subst w2
        if h : n = n2 then
          subst n2
          exact some ⟨HEq.rfl⟩
        else exact none
      else exact none
    | _ => none
  | .rmLit rm => match other with
    | .rmLit rm2 => by
      if h : rm = rm2 then
        subst rm2
        exact some ⟨HEq.rfl⟩
      else exact none
    | _ => none
  | .fpFromBits f a => match other with
    | .fpFromBits f2 a2 => by
      if h : f = f2 then
        subst f2
        exact do
          let ha ← matchExpr a a2
          return ⟨by
            cases eq_of_heq ha.down
            rfl⟩
      else exact none
    | _ => none
  | .fpToBits f a => match other with
    | .fpToBits f2 a2 => by
      if h : f = f2 then
        subst f2
        exact do
          let ha ← matchExpr a a2
          return ⟨by
            cases eq_of_heq ha.down
            rfl⟩
      else exact none
    | _ => none
  | .fpUnary op f a => match other with
    | .fpUnary op2 f2 a2 => by
      if h : op = op2 then
        subst op2
        if h : f = f2 then
          subst f2
          exact do
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .fpBinary op f a b => match other with
    | .fpBinary op2 f2 a2 b2 => by
      if h : op = op2 then
        subst op2
        if h : f = f2 then
          subst f2
          exact do
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .fpRounded op f rm a b => match other with
    | .fpRounded op2 f2 rm2 a2 b2 => by
      if h : op = op2 then
        subst op2
        if h : f = f2 then
          subst f2
          exact do
            let hrm ← matchExpr rm rm2
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq hrm.down
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .fpFma f rm a b c => match other with
    | .fpFma f2 rm2 a2 b2 c2 => by
      if h : f = f2 then
        subst f2
        exact do
          let hrm ← matchExpr rm rm2
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          let hc ← matchExpr c c2
          return ⟨by
            cases eq_of_heq hrm.down
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            cases eq_of_heq hc.down
            rfl⟩
      else exact none
    | _ => none
  | .fpSqrt f rm a => match other with
    | .fpSqrt f2 rm2 a2 => by
      if h : f = f2 then
        subst f2
        exact do
          let hrm ← matchExpr rm rm2
          let ha ← matchExpr a a2
          return ⟨by
            cases eq_of_heq hrm.down
            cases eq_of_heq ha.down
            rfl⟩
      else exact none
    | _ => none
  | .fpRoundToIntegral f rm a => match other with
    | .fpRoundToIntegral f2 rm2 a2 => by
      if h : f = f2 then
        subst f2
        exact do
          let hrm ← matchExpr rm rm2
          let ha ← matchExpr a a2
          return ⟨by
            cases eq_of_heq hrm.down
            cases eq_of_heq ha.down
            rfl⟩
      else exact none
    | _ => none
  | .fpCompare op f a b => match other with
    | .fpCompare op2 f2 a2 b2 => by
      if h : op = op2 then
        subst op2
        if h : f = f2 then
          subst f2
          exact do
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .fpClassify op f a => match other with
    | .fpClassify op2 f2 a2 => by
      if h : op = op2 then
        subst op2
        if h : f = f2 then
          subst f2
          exact do
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .fpToBv signed f w rm a => match other with
    | .fpToBv signed2 f2 w2 rm2 a2 => by
      if h : signed = signed2 then
        subst signed2
        if h : f = f2 then
          subst f2
          if h : w = w2 then
            subst w2
            exact do
              let hrm ← matchExpr rm rm2
              let ha ← matchExpr a a2
              return ⟨by
                cases eq_of_heq hrm.down
                cases eq_of_heq ha.down
                rfl⟩
          else exact none
        else exact none
      else exact none
    | _ => none
  | .fpFromBv signed w f rm a => match other with
    | .fpFromBv signed2 w2 f2 rm2 a2 => by
      if h : signed = signed2 then
        subst signed2
        if h : w = w2 then
          subst w2
          if h : f = f2 then
            subst f2
            exact do
              let hrm ← matchExpr rm rm2
              let ha ← matchExpr a a2
              return ⟨by
                cases eq_of_heq hrm.down
                cases eq_of_heq ha.down
                rfl⟩
          else exact none
        else exact none
      else exact none
    | _ => none
  | .fpCast src dst rm a => match other with
    | .fpCast src2 dst2 rm2 a2 => by
      if h : src = src2 then
        subst src2
        if h : dst = dst2 then
          subst dst2
          exact do
            let hrm ← matchExpr rm rm2
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq hrm.down
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .eqFp f a b => match other with
    | .eqFp f2 a2 b2 => by
      if h : f = f2 then
        subst f2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .eqRoundingMode a b => match other with
    | .eqRoundingMode a2 b2 => by
      exact do
        let ha ← matchExpr a a2
        let hb ← matchExpr b b2
        return ⟨by
          cases eq_of_heq ha.down
          cases eq_of_heq hb.down
          rfl⟩
    | _ => none
  | .constArray iw vw a => match other with
    | .constArray iw2 vw2 a2 => by
      if h : iw = iw2 then
        subst iw2
        if h : vw = vw2 then
          subst vw2
          exact do
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .boolNot a => match other with
    | .boolNot a2 => by
      exact do
        let ha ← matchExpr a a2
        return ⟨by
          cases eq_of_heq ha.down
          rfl⟩
    | _ => none
  | .boolAnd a b => match other with
    | .boolAnd a2 b2 => by
      exact do
        let ha ← matchExpr a a2
        let hb ← matchExpr b b2
        return ⟨by
          cases eq_of_heq ha.down
          cases eq_of_heq hb.down
          rfl⟩
    | _ => none
  | .boolOr a b => match other with
    | .boolOr a2 b2 => by
      exact do
        let ha ← matchExpr a a2
        let hb ← matchExpr b b2
        return ⟨by
          cases eq_of_heq ha.down
          cases eq_of_heq hb.down
          rfl⟩
    | _ => none
  | .bvBin op w a b => match other with
    | .bvBin op2 w2 a2 b2 => by
      if h : op = op2 then
        subst op2
        if h : w = w2 then
          subst w2
          exact do
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .bvNot w a => match other with
    | .bvNot w2 a2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          return ⟨by
            cases eq_of_heq ha.down
            rfl⟩
      else exact none
    | _ => none
  | .zeroExt w n a => match other with
    | .zeroExt w2 n2 a2 => by
      if h : w = w2 then
        subst w2
        if h : n = n2 then
          subst n2
          exact do
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .signExt w n a => match other with
    | .signExt w2 n2 a2 => by
      if h : w = w2 then
        subst w2
        if h : n = n2 then
          subst n2
          exact do
            let ha ← matchExpr a a2
            return ⟨by
              cases eq_of_heq ha.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .concat hi lo a b => match other with
    | .concat hi2 lo2 a2 b2 => by
      if h : hi = hi2 then
        subst hi2
        if h : lo = lo2 then
          subst lo2
          exact do
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .select iw vw mem key => match other with
    | .select iw2 vw2 mem2 key2 => by
      if h : iw = iw2 then
        subst iw2
        if h : vw = vw2 then
          subst vw2
          exact do
            let hmem ← matchExpr mem mem2
            let hkey ← matchExpr key key2
            return ⟨by
              cases eq_of_heq hmem.down
              cases eq_of_heq hkey.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .store iw vw mem key value => match other with
    | .store iw2 vw2 mem2 key2 value2 => by
      if h : iw = iw2 then
        subst iw2
        if h : vw = vw2 then
          subst vw2
          exact do
            let hmem ← matchExpr mem mem2
            let hkey ← matchExpr key key2
            let hvalue ← matchExpr value value2
            return ⟨by
              cases eq_of_heq hmem.down
              cases eq_of_heq hkey.down
              cases eq_of_heq hvalue.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .bvUlt w a b => match other with
    | .bvUlt w2 a2 b2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .bvUle w a b => match other with
    | .bvUle w2 a2 b2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .bvSlt w a b => match other with
    | .bvSlt w2 a2 b2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .bvSle w a b => match other with
    | .bvSle w2 a2 b2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .eqBool a b => match other with
    | .eqBool a2 b2 => by
      exact do
        let ha ← matchExpr a a2
        let hb ← matchExpr b b2
        return ⟨by
          cases eq_of_heq ha.down
          cases eq_of_heq hb.down
          rfl⟩
    | _ => none
  | .eqBv w a b => match other with
    | .eqBv w2 a2 b2 => by
      if h : w = w2 then
        subst w2
        exact do
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by
            cases eq_of_heq ha.down
            cases eq_of_heq hb.down
            rfl⟩
      else exact none
    | _ => none
  | .eqArray iw vw a b => match other with
    | .eqArray iw2 vw2 a2 b2 => by
      if h : iw = iw2 then
        subst iw2
        if h : vw = vw2 then
          subst vw2
          exact do
            let ha ← matchExpr a a2
            let hb ← matchExpr b b2
            return ⟨by
              cases eq_of_heq ha.down
              cases eq_of_heq hb.down
              rfl⟩
        else exact none
      else exact none
    | _ => none
  | .ite c a b => match other with
    | .ite c2 a2 b2 => by
      if h : s = t then
        subst t
        exact do
          let hc ← matchExpr c c2
          let ha ← matchExpr a a2
          let hb ← matchExpr b b2
          return ⟨by cases eq_of_heq hc.down; cases eq_of_heq ha.down; cases eq_of_heq hb.down; rfl⟩
      else exact none
    | _ => none
  | .extract (w := w) spec a => match other with
    | .extract (w := w2) spec2 a2 => by
      if h : w = w2 then
        subst w2
        if hs : spec = spec2 then
          subst spec2
          exact do
            let ha ← matchExpr a a2
            return ⟨by cases eq_of_heq ha.down; rfl⟩
        else exact none
      else exact none
    | _ => none
  | .letPar (Γ' := A) bs body => match other with
    | .letPar (Γ' := B) bs2 body2 => by
      if h : s = t then
        subst t
        if hc : A = B then
          subst B
          exact do
            let hb ← matchBindings bs bs2
            let he ← matchExpr body body2
            return ⟨by cases eq_of_heq hb.down; cases eq_of_heq he.down; rfl⟩
        else exact none
      else exact none
    | _ => none

/-- Bindings are matched structurally; RHSs retain their original context. -/
def matchBindings {A B : Ctx} (bs : Bindings Γ A) (other : Bindings Γ B) :
    Option (PLift (HEq bs other)) :=
  match bs with
  | .nil => match other with
    | .nil => some ⟨HEq.rfl⟩
    | _ => none
  | .cons (Γ' := A) name sort rhs rest => match other with
    | .cons (Γ' := B) name2 sort2 rhs2 rest2 => by
      if hn : name = name2 then
        subst name2
        if hs : sort = sort2 then
          subst sort2
          if hc : A = B then
            subst B
            exact do
              let he ← matchExpr rhs rhs2
              let hb ← matchBindings rest rest2
              return ⟨by cases eq_of_heq he.down; cases eq_of_heq hb.down; rfl⟩
          else exact none
        else exact none
      else exact none
    | _ => none

end

mutual

/-- Every exact projection expression is recognized, including shared lets. -/
theorem matchExpr_self : {Γ : Ctx} → {s : TermSort} →
    (e : Expr Γ s) → matchExpr e e = some ⟨HEq.rfl⟩
  | _, _, .var v => by
    unfold matchExpr
    simp only [dite_true]
  | _, _, .boolLit b => by
    unfold matchExpr
    simp only [dite_true]
  | _, _, .bvLit w n => by
    unfold matchExpr
    simp only [dite_true]
  | _, _, .rmLit rm => by
    unfold matchExpr
    simp only [dite_true]
  | _, _, .boolNot a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, Option.bind_some, matchExpr_self a]
  | _, _, .boolAnd a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, Option.bind_some, matchExpr_self a, matchExpr_self b]
  | _, _, .boolOr a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, Option.bind_some, matchExpr_self a, matchExpr_self b]
  | _, _, .bvBin op w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .bvNot w a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .eqBv w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .bvUlt w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .ite c a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self c, matchExpr_self a, matchExpr_self b]
  | _, _, .fpFromBits f a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .fpToBits f a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .fpUnary op f a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .fpBinary op f a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .fpRounded op f rm a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a, matchExpr_self b]
  | _, _, .fpFma f rm a b c => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a, matchExpr_self b, matchExpr_self c]
  | _, _, .fpSqrt f rm a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a]
  | _, _, .fpRoundToIntegral f rm a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a]
  | _, _, .fpCompare op f a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .fpClassify op f a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .fpToBv signed f w rm a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a]
  | _, _, .fpFromBv signed w f rm a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a]
  | _, _, .fpCast src dst rm a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rm, matchExpr_self a]
  | _, _, .eqFp f a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .eqRoundingMode a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, Option.bind_some, matchExpr_self a, matchExpr_self b]
  | _, _, .constArray iw vw a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .zeroExt w n a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .signExt w n a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .extract spec a => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a]
  | _, _, .concat hi lo a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .select iw vw mem key => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self mem, matchExpr_self key]
  | _, _, .store iw vw mem key value => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self mem, matchExpr_self key, matchExpr_self value]
  | _, _, .bvUle w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .bvSlt w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .bvSle w a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .eqBool a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, Option.bind_some, matchExpr_self a, matchExpr_self b]
  | _, _, .eqArray iw vw a b => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self a, matchExpr_self b]
  | _, _, .letPar bindings body => by
    unfold matchExpr
    simp only [bind, pure, Option.bind_some, dite_true, matchBindings_self bindings, matchExpr_self body]


theorem matchBindings_self : {Γ Γ' : Ctx} → (bs : Bindings Γ Γ') →
    matchBindings bs bs = some ⟨HEq.rfl⟩
  | _, _, .nil => rfl
  | _, _, .cons name sort rhs rest => by
    unfold matchBindings
    simp only [bind, pure, Option.bind_some, dite_true, matchExpr_self rhs, matchBindings_self rest]


end

end Fsoa.Compiler
