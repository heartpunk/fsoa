module

public import Fsoa.Mapping
public import Ayxg.WeakBisimulation

@[expose] public section

namespace Fsoa

/-- Finite silent execution, including zero steps. -/
inductive SilentStar (step : S → S → Prop) : S → S → Prop where
  | refl (s) : SilentStar step s s
  | cons : step s mid → SilentStar step mid t → SilentStar step s t

/-- Silence is determined by the fixed retained-state observation. -/
def Silent (step : S → S → Prop) (observe : S → V) (s t : S) : Prop :=
  step s t ∧ observe s = observe t

/-- Match one observed change, or stutter if there was no retained change.
Only silent steps may surround the matching observable step. -/
def WeakMatch (step : S → S → Prop) (observe : S → V)
    (before after : V) (s t : S) : Prop :=
  observe s = before ∧ observe t = after ∧
  ((before = after ∧ SilentStar (Silent step observe) s t) ∨
   (before ≠ after ∧ ∃ a b,
      SilentStar (Silent step observe) s a ∧
      step a b ∧ observe a = before ∧ observe b = after ∧
      SilentStar (Silent step observe) b t))

/-- The state-only view used by the minimizer. A change emits its retained
    destination. Operation boundaries need a visible event even when the
    retained state is unchanged. -/
def observedSystem (step : S → S → Prop) (observe : S → V) : Ayxg.LTS.System S V where
  Tr s event t := step s t ∧
    match event with
    | none => observe s = observe t
    | some value => observe s ≠ observe t ∧ value = observe t

/-- Pointwise agreement and the same divergence-sensitive execution law
    as projection. -/
def WeakBisimulation (sourceStep : S → S → Prop)
    (targetStep : V → V → Prop) (observe : S → V)
    (R : S → V → Prop) : Prop :=
  (∀ s t, R s t → observe s = t) ∧
  Ayxg.LTS.WeakBisimulation (observedSystem sourceStep observe)
    (observedSystem targetStep id) R

theorem WeakBisimulation.compatible
    {sourceStep : S → S → Prop} {targetStep : V → V → Prop}
    {observe : S → V} {R : S → V → Prop}
    (h : WeakBisimulation sourceStep targetStep observe R)
    {s : S} {t : V} (related : R s t) (events : List V) :
    Compatibility.Compatible
      (.ofReading (fun u v => u = s ∧ Ayxg.LTS.Trace (observedSystem sourceStep observe) u events v)
        (fun u x => observe u = x))
      (.ofReading (fun u v => u = t ∧ Ayxg.LTS.Trace (observedSystem targetStep id) u events v) Eq) :=
  h.2.compatible (fun a b ab x => iff_of_eq (congrArg (fun y => y = x) (h.1 a b ab))) related events

theorem WeakBisimulation.divergence
    {sourceStep : S → S → Prop} {targetStep : V → V → Prop}
    {observe : S → V} {R : S → V → Prop}
    (h : WeakBisimulation sourceStep targetStep observe R)
    {s : S} {t : V} (related : R s t) :
    Ayxg.LTS.Diverges (observedSystem sourceStep observe) s ↔
      Ayxg.LTS.Diverges (observedSystem targetStep id) t :=
  h.2.divergence related

/-- Regression: the old weak match could stutter forever against a halt. -/
theorem WeakBisimulation.noLostLoop {step : S → S → Prop}
    {target : V → V → Prop} {observe : S → V} {R : S → V → Prop}
    {s : S} {t : V} (related : R s t) (loop : step s s)
    (halted : ∀ u, ¬ target t u) : ¬ WeakBisimulation step target observe R := by
  intro bisim
  have infinite : Ayxg.LTS.Diverges (observedSystem step observe) s :=
    ⟨fun _ => s, rfl, fun _ => ⟨loop, rfl⟩⟩
  obtain ⟨run, rfl, next⟩ := (bisim.divergence related).mp infinite
  exact halted _ (next 0).1

namespace Compiler

private theorem match_refl (step : S → S → Prop) (obs : S → V) (s : S) :
    WeakMatch step obs (obs s) (obs s) s s :=
  ⟨rfl, rfl, Or.inl ⟨rfl, .refl _⟩⟩

theorem step_weakMatch (step : S → S → Prop) (obs : S → V)
    (h : step s t) : WeakMatch step obs (obs s) (obs t) s t := by
  refine ⟨rfl, rfl, ?_⟩
  by_cases same : obs s = obs t
  · exact Or.inl ⟨same, .cons ⟨h, same⟩ (.refl _)⟩
  · exact Or.inr ⟨same, s, t, .refl _, h, rfl, rfl, .refl _⟩

private theorem silent_id_eq (path : SilentStar (Silent step id) s t) : s = t := by
  induction path with
  | refl => rfl
  | cons edge tail ih => exact edge.2.trans ih

/-- With no hidden target state, target weak matching is equality or one edge. -/
theorem target_match_iff (step : S → S → Prop) (s t : S) :
    WeakMatch step id s t s t ↔ s = t ∨ step s t := by
  constructor
  · intro h
    rcases h.2.2 with same | visible
    · exact Or.inl same.1
    · obtain ⟨_, a, b, beforePath, edge, _, _, suffix⟩ := visible
      have ha := silent_id_eq beforePath
      have hb := silent_id_eq suffix
      subst a
      subst b
      exact Or.inr edge
  · rintro (same | edge)
    · subst t; exact match_refl step id s
    · exact step_weakMatch step id edge

end Compiler

end Fsoa
