module

public import Fsoa.Compiler.Factor

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

namespace Construction
mutual
/-- Independent syntax coverage: inputs must be bound, and every operation's
children must be covered. No compound expression can be declared retained. -/
def Covered {R : Env S → Env T → Prop} (reads : InputReads R) : Expr S sort → Prop
  | .var v => ∃ value, reads.read v = some value
  | .boolLit _b => True
  | .bvLit _w _n => True
  | .rmLit _rm => True
  | .boolNot a => Covered reads a
  | .boolAnd a b => Covered reads a ∧ Covered reads b
  | .boolOr a b => Covered reads a ∧ Covered reads b
  | .bvBin _op _w a b => Covered reads a ∧ Covered reads b
  | .bvNot _w a => Covered reads a
  | .eqBv _w a b => Covered reads a ∧ Covered reads b
  | .bvUlt _w a b => Covered reads a ∧ Covered reads b
  | .ite c a b => Covered reads c ∧ Covered reads a ∧ Covered reads b
  | .fpFromBits _f a => Covered reads a
  | .fpToBits _f a => Covered reads a
  | .fpUnary _op _f a => Covered reads a
  | .fpBinary _op _f a b => Covered reads a ∧ Covered reads b
  | .fpRounded _op _f rm a b => Covered reads rm ∧ Covered reads a ∧ Covered reads b
  | .fpFma _f rm a b c => Covered reads rm ∧ Covered reads a ∧ Covered reads b ∧ Covered reads c
  | .fpSqrt _f rm a => Covered reads rm ∧ Covered reads a
  | .fpRoundToIntegral _f rm a => Covered reads rm ∧ Covered reads a
  | .fpCompare _op _f a b => Covered reads a ∧ Covered reads b
  | .fpClassify _op _f a => Covered reads a
  | .fpToBv _signed _f _w rm a => Covered reads rm ∧ Covered reads a
  | .fpFromBv _signed _w _f rm a => Covered reads rm ∧ Covered reads a
  | .fpCast _src dst rm a => Covered reads rm ∧ Covered reads a
  | .eqFp _f a b => Covered reads a ∧ Covered reads b
  | .eqRoundingMode a b => Covered reads a ∧ Covered reads b
  | .constArray _iw _vw a => Covered reads a
  | .zeroExt _w _n a => Covered reads a
  | .signExt _w _n a => Covered reads a
  | .extract _spec a => Covered reads a
  | .concat _hi _lo a b => Covered reads a ∧ Covered reads b
  | .select _iw _vw mem key => Covered reads mem ∧ Covered reads key
  | .store _iw _vw mem key value => Covered reads mem ∧ Covered reads key ∧ Covered reads value
  | .bvUle _w a b => Covered reads a ∧ Covered reads b
  | .bvSlt _w a b => Covered reads a ∧ Covered reads b
  | .bvSle _w a b => Covered reads a ∧ Covered reads b
  | .eqBool a b => Covered reads a ∧ Covered reads b
  | .eqArray _iw _vw a b => Covered reads a ∧ Covered reads b
  | .letPar bs body => CoveredBindings reads bs ∧ Covered (bindingReads reads bs) body

def CoveredBindings {R : Env S → Env T → Prop} (reads : InputReads R) : Bindings S S' → Prop
  | .nil => True
  | .cons _ _ rhs rest => Covered reads rhs ∧ CoveredBindings reads rest
end

mutual
theorem covered_construct {R : Env S → Env T → Prop} (reads : InputReads R) :
    (e : Expr S sort) → Covered reads e → ∃ value, constructExpr reads e = .ok value
  | .var v, h => by
    obtain ⟨value, found⟩ := h
    exact ⟨value, by simp only [constructExpr, found]⟩
  | .boolLit b, _ => ⟨_, rfl⟩
  | .bvLit w n, _ => ⟨_, rfl⟩
  | .rmLit rm, _ => ⟨_, rfl⟩
  | .boolNot a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .boolAnd a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .boolOr a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvBin op w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvNot w a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .eqBv w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvUlt w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .ite c a b, h => by
    obtain ⟨c', hc⟩ := covered_construct reads c h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2.2
    rw [constructExpr.eq_def]
    simp only [hc, ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpFromBits f a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpToBits f a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpUnary op f a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpBinary op f a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpRounded op f rm a b, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpFma f rm a b c, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2.2.1
    obtain ⟨c', hc⟩ := covered_construct reads c h.2.2.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, hb, hc, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpSqrt f rm a, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpRoundToIntegral f rm a, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpCompare op f a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpClassify op f a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpToBv signed f w rm a, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpFromBv signed w f rm a, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .fpCast src dst rm a, h => by
    obtain ⟨rm', hrm⟩ := covered_construct reads rm h.1
    obtain ⟨a', ha⟩ := covered_construct reads a h.2
    rw [constructExpr.eq_def]
    simp only [hrm, ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .eqFp f a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .eqRoundingMode a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .constArray iw vw a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .zeroExt w n a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .signExt w n a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .extract spec a, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h
    rw [constructExpr.eq_def]
    simp only [ha, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .concat hi lo a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .select iw vw mem key, h => by
    obtain ⟨mem', hmem⟩ := covered_construct reads mem h.1
    obtain ⟨key', hkey⟩ := covered_construct reads key h.2
    rw [constructExpr.eq_def]
    simp only [hmem, hkey, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .store iw vw mem key value, h => by
    obtain ⟨mem', hmem⟩ := covered_construct reads mem h.1
    obtain ⟨key', hkey⟩ := covered_construct reads key h.2.1
    obtain ⟨value', hvalue⟩ := covered_construct reads value h.2.2
    rw [constructExpr.eq_def]
    simp only [hmem, hkey, hvalue, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvUle w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvSlt w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .bvSle w a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .eqBool a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .eqArray iw vw a b, h => by
    obtain ⟨a', ha⟩ := covered_construct reads a h.1
    obtain ⟨b', hb⟩ := covered_construct reads b h.2
    rw [constructExpr.eq_def]
    simp only [ha, hb, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
  | .letPar bs body, h => by
    obtain ⟨bs', hbs⟩ := covered_constructBindings reads bs h.1
    obtain ⟨body', hbody⟩ := covered_construct (bindingReads reads bs) body h.2
    rw [constructExpr.eq_def]
    simp only [hbs, hbody, Except.mapError, bind, Except.bind, pure]
    exact ⟨_, rfl⟩

theorem covered_constructBindings {R : Env S → Env T → Prop} (reads : InputReads R) :
    (bs : Bindings S S') → CoveredBindings reads bs → ∃ value, constructBindings reads bs = .ok value
  | .nil, _ => ⟨_, rfl⟩
  | .cons _ _ rhs rest, h => by
    obtain ⟨rhs', hrhs⟩ := covered_construct reads rhs h.1
    obtain ⟨rest', hrest⟩ := covered_constructBindings reads rest h.2
    simp only [constructBindings, hrhs, hrest, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
end

theorem covered_constructUpdate {R : Env S → Env T → Prop} (reads : InputReads R) :
    {O : Ctx} → (rhs : Subst O S) → (∀ {sort} (v : Var O sort), Covered reads (rhs v)) →
    ∃ value, constructUpdate reads rhs = .ok value
  | [], _, _ => ⟨_, rfl⟩
  | _ :: _, rhs, h => by
    obtain ⟨head, hh⟩ := covered_construct reads (rhs .here) (h .here)
    obtain ⟨tail, ht⟩ := covered_constructUpdate reads (fun v => rhs (.there v)) (fun v => h (.there v))
    simp only [constructUpdate, hh, ht, Except.mapError, bind, Except.bind, pure]
    exact ⟨_, rfl⟩

theorem covered_constructLabel {R : Env S → Env T → Prop} (reads : InputReads R)
    (guard : Expr S .bool) (rhs : Subst T S) (hg : Covered reads guard)
    (hu : ∀ {sort} (v : Var T sort), Covered reads (rhs v)) :
    ∃ value, constructLabel reads guard rhs = .ok value := by
  obtain ⟨g, hguard⟩ := covered_construct reads guard hg
  obtain ⟨u, hupdate⟩ := covered_constructUpdate reads rhs hu
  simp only [constructLabel, hguard, hupdate, Except.mapError, bind, Except.bind, pure]
  exact ⟨_, rfl⟩

theorem covered_constructLabels {R : Env S → Env T → Prop} (projection : Subst T S) (reads : InputReads R)
    (labels : List (SymbolicLabel S))
    (h : ∀ label ∈ labels, Covered reads label.guard ∧
      ∀ {sort} (v : Var T sort), Covered reads (outputExpressions projection label v)) :
    ∃ sequence, constructLabels projection reads labels = .ok sequence := by
  induction labels with
  | nil => exact ⟨_, rfl⟩
  | cons label rest ih =>
    have first := h label (by simp)
    obtain ⟨head, hh⟩ := covered_constructLabel reads _ _ first.1 first.2
    obtain ⟨tail, ht⟩ := ih (fun label member => h label (by simp [member]))
    simp only [constructLabels, hh, ht, Except.mapError, bind, Except.bind, pure]
    exact ⟨_, rfl⟩
end Construction

/-- Coverage concerns every actual bounded edge and its simultaneously projected
outputs. Cycles need no additional hypothesis. -/
def LocallyCovered (p : Problem) : Prop :=
  ∀ edge ∈ p.edges, Construction.Covered p.inputs edge.label.guard ∧
    ∀ {sort} (v : Var p.target sort),
      Construction.Covered p.inputs (Construction.outputExpressions p.projection edge.label v)

theorem compile_of_locally_covered (p : Problem) (covered : LocallyCovered p) :
    ∃ compiled : BuiltProgram p, constructProgram p = .ok compiled := by
  obtain ⟨sequence, h⟩ := Construction.covered_constructLabels p.projection p.inputs
    (p.edges.map (fun edge => edge.label)) (by
      intro label member
      obtain ⟨edge, edgeMember, rfl⟩ := List.mem_map.mp member
      exact covered edge edgeMember)
  unfold constructProgram
  split
  · rename_i failure
    rw [h] at failure
    cases failure
  · exact ⟨_, rfl⟩

theorem unhandled_not_locally_covered {p : Problem} {issue : Construction.InputIssue p.source p.target}
    (missed : constructProgram p = .error issue) :
    ¬ LocallyCovered p := by
  intro covered
  obtain ⟨compiled, h⟩ := compile_of_locally_covered p covered
  rw [missed] at h
  cases h

end Fsoa.Compiler
