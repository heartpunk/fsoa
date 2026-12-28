import Fsoa.Compiler
import Fsoa.Compiler.StateEquality

namespace Fsoa.Compiler
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

/-- Syntactic equality of mapping constraints, with a proof on success.
A miss is inconclusive. -/
def matchConstraints : (a b : Constraints Γ) → Option (PLift (a = b))
  | .atom a, .atom b => do
      let same ← matchExpr a b
      return ⟨by cases same.down; rfl⟩
  | .and a b, .and c d => do
      let left ← matchConstraints a c
      let right ← matchConstraints b d
      return ⟨by cases left.down; cases right.down; rfl⟩
  | .forallBv name width a, .forallBv name' width' b => by
      if hn : name = name' then
        subst name'
        if hw : width = width' then
          subst width'
          exact (matchConstraints a b).map fun same => ⟨by cases same.down; rfl⟩
        else exact none
      else exact none
  | _, _ => none

/-- A control comparison never rules out a successor without proof. -/
inductive ControlComparison {Γ : Ctx} {sort : TermSort} (left right : Expr Γ sort) where
  | equal (proof : ∀ env, Eval.eval env left = Eval.eval env right)
  | different (proof : ∀ env, Eval.eval env left ≠ Eval.eval env right)
  | unknown

/-- Recognize identical expressions and literal control values. Everything
else remains undecided for a symbolic comparison. -/
def compareControl {Γ : Ctx} {sort : TermSort} (left right : Expr Γ sort) :
    ControlComparison left right := by
  match matchExpr left right with
  | some same =>
      apply ControlComparison.equal
      intro env
      cases same.down
      rfl
  | none =>
      match left, right with
      | .bvLit width a, .bvLit _ b =>
          if h : BitVec.ofNat width a = BitVec.ofNat width b then
            exact .equal (fun _ => h)
          else exact .different (fun _ => h)
      | .boolLit a, .boolLit b =>
          if h : a = b then exact .equal (fun _ => h)
          else exact .different (fun _ => h)
      | _, _ => exact .unknown

inductive SiteComparison {Γ control : Ctx} (left right : SymbolicView Γ control) where
  | equal (proof : ∀ env, Subst.eval left env = Subst.eval right env)
  | different (proof : ∀ env, Subst.eval left env ≠ Subst.eval right env)
  | unknown

/-- Compare every component of a symbolic control location. -/
def compareSites {Γ : Ctx} : {control : Ctx} →
    (left right : SymbolicView Γ control) → SiteComparison left right
  | [], _, _ => .equal (fun _ => rfl)
  | _ :: _, left, right => by
      let tail := compareSites (fun v => left (.there v)) (fun v => right (.there v))
      match compareControl (left .here) (right .here), tail with
      | .different different, _ =>
          exact .different (fun env same => different env (by
            exact (show _ ∧ _ from by simpa only [Subst.eval, Env.cons.injEq] using same).1))
      | _, .different different =>
          exact .different (fun env same => different env (by
            exact (show _ ∧ _ from by simpa only [Subst.eval, Env.cons.injEq] using same).2))
      | .equal head, .equal tail =>
          exact .equal (fun env => by
            simp only [Subst.eval, Env.cons.injEq]
            exact ⟨head env, tail env⟩)
      | _, _ => exact .unknown

private def entryMatches {Γ : Ctx} (entry : Expr Γ .bool) : {control : Ctx} →
    SymbolicView Γ control → SymbolicView Γ control → Bool
  | [], _, _ => true
  | _ :: _, view, site =>
      (Construction.findBoolConjunct (valueEq (view .here) (site .here)) entry).isSome &&
        entryMatches entry (fun v => view (.there v)) (fun v => site (.there v))

open ControlIndex (siteKey)

private def successorIndex (p : Problem) (candidates : List (IndexedCandidate p)) : SuccessorIndex p :=
  ControlIndex.build (fun candidate => siteKey candidate.1.val.sourceControl) candidates

/-- This queue prioritizes literal hits. The remaining worklist retains all other edges. -/
private def candidatesAt {p : Problem} (index : SuccessorIndex p)
    (key : Option Nat) : List (IndexedCandidate p) :=
  match key with
  | none => []
  | some k => ControlIndex.bucket index (some k)

/-- Enqueue selected candidates, preserving unresolved symbolic comparisons. -/
private def enqueueAt (p : Problem) (site : SymbolicView p.source p.controlCtx)
    (prior : SymbolicLabel p.source) (work : Worklist p)
    (candidates : List (IndexedCandidate p)) : Worklist p :=
  let (ready, pending, remaining) := candidates.foldr (fun candidate (ready, pending, remaining) =>
    let candidateSite : SymbolicView p.source p.controlCtx := fun v =>
      (candidate.1.val.sourceControl v).subst prior.update.toSubst
    let item : WorkItem p := ⟨candidate, prior⟩
    match compareSites site candidateSite with
    | .equal _ => (item :: ready, pending, remaining.erase candidate.2)
    | .different _ => (ready, pending, remaining)
    | .unknown => (ready, item :: pending, remaining.erase candidate.2))
    ([], [], work.remaining)
  ⟨work.ready.enqueueAll ready, remaining,
    work.pendingComparison.enqueueAll pending, work.deferred, work.successors⟩

/-- Start at the supplied entry; prepare the successor index once. -/
def entryWorklist (p : Problem) : Worklist p :=
  let candidates := p.indexedEdges.attach.zipIdx
  let index := successorIndex p candidates
  let remaining := candidates.foldl (fun map candidate => map.insert candidate.2 candidate) ({} : Std.TreeMap Nat (IndexedCandidate p) compare)
  let work : Worklist p := ⟨WorkQueue.empty, remaining, WorkQueue.empty, WorkQueue.empty, index⟩
  let prior : SymbolicLabel p.source := ⟨p.entry.formulaAt (), StateUpdate.identity p.source⟩
  match candidates.find? (fun candidate =>
      entryMatches (p.entry.formulaAt ()) p.controlView candidate.1.val.sourceControl) with
  | none =>
      if candidates.isEmpty then work
      else { work with deferred := work.deferred.enqueueAll [⟨prior⟩] }
  | some candidate =>
      let site : SymbolicView p.source p.controlCtx := fun v =>
        (candidate.1.val.sourceControl v).subst prior.update.toSubst
      let key := siteKey site
      let selected := match key with
        | none => [candidate]
        | some _ => candidatesAt index key
      let queued := enqueueAt p site prior work selected
      if key.isNone || index.hasSymbolic then
        { queued with deferred := queued.deferred.enqueueAll [⟨prior⟩] }
      else queued

/-- After processing an edge, enqueue only its indexed successors. -/
def enqueueSuccessors (p : Problem) (work : Worklist p) (item : WorkItem p) : Worklist p :=
  let edge := p.boundedEdge item.candidate.1.val.edge
  let prior := item.prior.compose edge.label
  let site : SymbolicView p.source p.controlCtx := fun v =>
    (p.controlView v).subst prior.update.toSubst
  let key := siteKey site
  let next := enqueueAt p site prior work (candidatesAt work.successors key)
  if key.isNone || work.successors.hasSymbolic then
    { next with deferred := next.deferred.enqueueAll [⟨prior⟩] }
  else next

/-- Compare a substituted conjunction incrementally. A mismatch in an early
conjunct does not require constructing the remaining substituted expressions. -/
def matchSubstitutedBool (σ : Subst Γ Γ) : (expression : Expr Γ .bool) →
    Option (PLift (expression.subst σ = expression))
  | .boolAnd left right => do
      let sameLeft ← matchSubstitutedBool σ left
      let sameRight ← matchSubstitutedBool σ right
      return ⟨by simp only [Expr.subst]; rw [sameLeft.down, sameRight.down]⟩
  | expression => (matchExpr (expression.subst σ) expression).map fun same => ⟨eq_of_heq same.down⟩
termination_by expression => sizeOf expression

omit [FPInterpretation] in
private theorem isSome_map (f : α → β) (value : Option α) :
    (value.map f).isSome = value.isSome := by
  cases value <;> rfl

omit [FPInterpretation] in
/-- Incremental comparison does not miss syntactically unchanged formulas. -/
theorem matchSubstitutedBool_complete (σ : Subst Γ Γ) (expression : Expr Γ .bool)
    (same : expression.subst σ = expression) :
    (matchSubstitutedBool σ expression).isSome = true := by
  cases expression with
  | boolAnd left right =>
      have both : left.subst σ = left ∧ right.subst σ = right := by
        simpa only [Expr.subst, Expr.boolAnd.injEq] using same
      have leftFound := matchSubstitutedBool_complete σ left both.1
      have rightFound := matchSubstitutedBool_complete σ right both.2
      cases hleft : matchSubstitutedBool σ left <;>
        cases hright : matchSubstitutedBool σ right <;>
        simp_all [matchSubstitutedBool]
  | _ =>
      simp only [matchSubstitutedBool, isSome_map]
      rw [same, matchExpr_self]
      rfl
termination_by sizeOf expression

/-- Compare a substituted mapping incrementally, including indexed clauses. -/
def matchSubstitutedConstraints (σ : Subst Γ Γ) : (constraints : Constraints Γ) →
    Option (PLift (constraints.subst σ = constraints))
  | .atom expression => (matchSubstitutedBool σ expression).map fun same =>
      ⟨by simp only [Constraints.subst]; rw [same.down]⟩
  | .and left right => do
      let sameLeft ← matchSubstitutedConstraints σ left
      let sameRight ← matchSubstitutedConstraints σ right
      return ⟨by simp only [Constraints.subst]; rw [sameLeft.down, sameRight.down]⟩
  | .forallBv name width body =>
      (matchSubstitutedConstraints (Constraints.liftSubst ⟨name, .bv width⟩ σ) body).map fun same =>
        ⟨by simp only [Constraints.subst]; rw [same.down]⟩

omit [FPInterpretation] in
/-- The incremental check accepts every syntactically unchanged mapping. -/
theorem matchSubstitutedConstraints_complete (σ : Subst Γ Γ) (constraints : Constraints Γ)
    (same : constraints.subst σ = constraints) :
    (matchSubstitutedConstraints σ constraints).isSome = true := by
  cases constraints with
  | atom expression =>
      have exprSame : expression.subst σ = expression := by
        simpa only [Constraints.subst, Constraints.atom.injEq] using same
      have found := matchSubstitutedBool_complete σ expression exprSame
      cases h : matchSubstitutedBool σ expression <;>
        simp_all [matchSubstitutedConstraints]
  | and left right =>
      have both : left.subst σ = left ∧ right.subst σ = right := by
        simpa only [Constraints.subst, Constraints.and.injEq] using same
      have foundLeft := matchSubstitutedConstraints_complete σ left both.1
      have foundRight := matchSubstitutedConstraints_complete σ right both.2
      cases hleft : matchSubstitutedConstraints σ left <;>
        cases hright : matchSubstitutedConstraints σ right <;>
        simp_all [matchSubstitutedConstraints]
  | forallBv name width body =>
      have bodySame : body.subst (Constraints.liftSubst ⟨name, .bv width⟩ σ) = body := by
        apply eq_of_heq
        simpa only [Constraints.subst, Constraints.forallBv.injEq, true_and] using same
      have found := matchSubstitutedConstraints_complete
        (Constraints.liftSubst ⟨name, .bv width⟩ σ) body bodySame
      cases h : matchSubstitutedConstraints (Constraints.liftSubst ⟨name, .bv width⟩ σ) body <;>
        simp_all [matchSubstitutedConstraints]
termination_by sizeOf constraints

/-- Variables of a given sort in a context. -/
def slotsOfSort (sort : TermSort) : (ctx : Ctx) → List (Var ctx sort)
  | [] => []
  | ⟨name, s⟩ :: rest => by
      let tail : List (Var (⟨name, s⟩ :: rest) sort) :=
        (slotsOfSort sort rest).map Var.there
      by_cases same : s = sort
      · subst s
        exact .here :: tail
      · exact tail

private def slotIndex : {Γ : Ctx} → {sort : TermSort} → Var Γ sort → Nat
  | _, _, .here => 0
  | _, _, .there v => slotIndex v + 1

omit [FPInterpretation] in
private theorem slotIndex_injective {Γ : Ctx} {sort : TermSort} (a b : Var Γ sort)
    (same : slotIndex a = slotIndex b) : a = b := by
  induction a with
  | here =>
      cases b with
      | here => rfl
      | there b => simp [slotIndex] at same
  | there a ih =>
      cases b with
      | here => simp [slotIndex] at same
      | there b =>
          have inner : slotIndex a = slotIndex b := by simpa [slotIndex] using same
          exact congrArg Var.there (ih b inner)

/-- Equalities explicitly present in an AYXG Boolean expression. -/
private def equalities {Γ : Ctx} : Expr Γ .bool → List (Σ sort, Expr Γ sort × Expr Γ sort)
  | .boolAnd a b => equalities a ++ equalities b
  | .eqBool a b => [⟨.bool, a, b⟩]
  | .eqBv width a b => [⟨.bv width, a, b⟩]
  | .eqArray iw vw a b => [⟨.array iw vw, a, b⟩]
  | .eqFp format a b => [⟨.fp format, a, b⟩]
  | .eqRoundingMode a b => [⟨.roundingMode, a, b⟩]
  | _ => []

private def constraintEqualities {Γ : Ctx} : Constraints Γ → List (Σ sort, Expr Γ sort × Expr Γ sort)
  | .atom expression => equalities expression
  | .and a b => constraintEqualities a ++ constraintEqualities b
  | .forallBv _ _ _ => []

/-- Remove the target half only when every variable actually comes from the source. -/
private def sourceHalfReads (p : Problem) :
    Construction.InputReads (fun (joint : Env (p.source ++ p.target)) (source : Env p.source) =>
      ∃ target : Env p.target, joint = pairEnv source target) :=
  { read := fun {sort} v => (slotsOfSort sort p.source).findSome? fun source =>
    if same : v = leftVar source then
      some ⟨.var source, by
        intro joint s related
        obtain ⟨target, rfl⟩ := related
        subst v
        simp [Eval.eval, pair_lookup_left]⟩
    else none }

/-- Read a retained value using its explicit source expression in the mapping. -/
private def mappedTargetInput (p : Problem) {sort : TermSort} (target : Var p.target sort) :
    Option (Construction.CheckedExpr (fun t s => p.mapping.val.Relates s t) (.var target)) :=
  (constraintEqualities p.mapping.val.constraint).findSome? fun ⟨candidateSort, left, right⟩ => by
    if sameSort : candidateSort = sort then
      subst candidateSort
      let targetExpr : Expr (p.source ++ p.target) sort := .var (rightVar p.source target)
      let trySide (sourceExpr targetSide : Expr (p.source ++ p.target) sort) (reversed : Bool) :
          Option (Construction.CheckedExpr (fun t s => p.mapping.val.Relates s t) (.var target)) := do
        let _ ← matchExpr targetSide targetExpr
        let projected ← (Construction.constructExpr (sourceHalfReads p) sourceExpr).toOption
        let needle := if reversed then valueEq targetExpr sourceExpr else valueEq sourceExpr targetExpr
        let found ← Construction.findBindingConjunct needle p.mapping.val.constraint
        return ⟨projected.val, by
          intro t s related
          have sourceValue := projected.property (pairEnv s t) s ⟨t, rfl⟩
          have equal : Eval.eval (pairEnv s t) sourceExpr = Eval.eval (pairEnv s t) targetExpr := by
            cases reversed with
            | false => exact (valueEq_true sourceExpr targetExpr (pairEnv s t)).mp (found.down (pairEnv s t) related)
            | true => exact ((valueEq_true targetExpr sourceExpr (pairEnv s t)).mp (found.down (pairEnv s t) related)).symm
          simpa [targetExpr, Eval.eval, SymbolicView.lookup_right] using sourceValue.trans equal⟩
      exact (trySide left right false).orElse fun _ => trySide right left true
    else exact none

/-- Recover a target slot from a source slot only when the supplied mapping
contains their equality. -/
def directTargetInput (p : Problem) {sort : TermSort} (target : Var p.target sort) :
    Option (Construction.CheckedExpr (fun t s => p.mapping.val.Relates s t) (.var target)) :=
  (mappedTargetInput p target).orElse fun _ =>
  (slotsOfSort sort p.source).findSome? fun source =>
    let equality : Expr (p.source ++ p.target) .bool :=
      valueEq (.var (leftVar source)) (.var (rightVar p.source target))
    match Construction.findBindingConjunct equality p.mapping.val.constraint with
    | none => none
    | some evidence => some ⟨.var source, by
        intro t s related
        have h := (valueEq_true (.var (leftVar source)) (.var (rightVar p.source target))
          (pairEnv s t)).mp (evidence.down (pairEnv s t) related)
        simp only [Eval.eval, pair_lookup_left, SymbolicView.lookup_right] at h
        exact h⟩

/-- A target array is related to a source byte expression at every logical index. -/
private structure PointwiseClause (p : Problem) (constraints : Constraints (p.source ++ p.target))
    {iw vw : Nat} (target : Var p.target (.array iw vw)) where
  name : String
  value : Expr (⟨name, .bv iw⟩ :: p.source) (.bv vw)
  agrees : ∀ source guest, constraints.Holds (pairEnv source guest) → ∀ index : BitVec iw,
    Env.lookup guest target index = Eval.eval (.cons index source) value

/-- Find the indexed byte clause in the supplied mapping; no source array is constructed. -/
private def findPointwiseClause (p : Problem) {iw vw : Nat}
    (target : Var p.target (.array iw vw)) : (constraints : Constraints (p.source ++ p.target)) →
    Option (PointwiseClause p constraints target)
  | .atom _ => none
  | .and left right =>
    match findPointwiseClause p target left with
    | some found => some ⟨found.name, found.value, fun s t h index => found.agrees s t h.1 index⟩
    | none => (findPointwiseClause p target right).map fun found =>
      ⟨found.name, found.value, fun s t h index => found.agrees s t h.2 index⟩
  | .forallBv name width body => by
    if sameWidth : width = iw then
      subst width
      match body with
      | .atom expression =>
        let decl : Decl := ⟨name, .bv iw⟩
        let targetRead : Expr (decl :: (p.source ++ p.target)) (.bv vw) :=
          .select iw vw (.var (.there (rightVar p.source target))) (.var .here)
        exact (equalities expression).findSome? fun ⟨candidateSort, left, right⟩ => by
          if sameSort : candidateSort = .bv vw then
            subst candidateSort
            let trySide (sourceExpr targetSide : Expr (decl :: (p.source ++ p.target)) (.bv vw))
                (reversed : Bool) : Option (PointwiseClause p (.forallBv name iw (.atom expression)) target) := do
              let _ ← matchExpr targetSide targetRead
              let projected ← (Construction.constructExpr
                (Construction.liftReads decl (sourceHalfReads p)) sourceExpr).toOption
              let needle := if reversed then valueEq targetRead sourceExpr else valueEq sourceExpr targetRead
              let found ← Construction.findBoolConjunct needle expression
              return ⟨name, projected.val, by
                intro source guest related index
                have projectedValue := projected.property (.cons index (pairEnv source guest))
                  (.cons index source) ⟨rfl, guest, rfl⟩
                have valid : Eval.evalBool (.cons index (pairEnv source guest)) expression = true :=
                  related index
                have equal : Eval.eval (.cons index (pairEnv source guest)) sourceExpr =
                    Eval.eval (.cons index (pairEnv source guest)) targetRead := by
                  cases reversed with
                  | false => exact (valueEq_true sourceExpr targetRead _).mp (found.down _ valid)
                  | true => exact ((valueEq_true targetRead sourceExpr _).mp (found.down _ valid)).symm
                have targetValue : Eval.eval (.cons index (pairEnv source guest)) targetRead =
                    Env.lookup guest target index := by
                  change (Env.lookup (pairEnv source guest) (rightVar p.source target)) index = _
                  rw [SymbolicView.lookup_right]
                rw [targetValue] at equal
                exact (projectedValue.trans equal).symm⟩
            exact (trySide left right false).orElse fun _ => trySide right left true
          else exact none
      | _ => exact none
    else exact none

/-- Recover a source input from a directly corresponding target slot. -/
def directSourceInput (p : Problem) {sort : TermSort} (source : Var p.source sort) :
    Option (Construction.CheckedExpr p.mapping.val.Relates (.var source)) :=
  (constraintEqualities p.mapping.val.constraint).findSome? fun ⟨candidateSort, left, right⟩ => by
    if sameSort : candidateSort = sort then
      subst candidateSort
      let sourceExpr : Expr (p.source ++ p.target) sort := .var (leftVar source)
      let trySide (sourceSide targetSide : Expr (p.source ++ p.target) sort) (reversed : Bool) :
          Option (Construction.CheckedExpr p.mapping.val.Relates (.var source)) := do
        let _ ← matchExpr sourceSide sourceExpr
        let target ← (slotsOfSort sort p.target).find? fun v =>
          (matchExpr targetSide (.var (rightVar p.source v))).isSome
        let targetExpr : Expr (p.source ++ p.target) sort := .var (rightVar p.source target)
        let needle := if reversed then valueEq targetExpr sourceExpr else valueEq sourceExpr targetExpr
        let found ← Construction.findBindingConjunct needle p.mapping.val.constraint
        return ⟨.var target, by
          intro s t related
          have equal : Eval.eval (pairEnv s t) targetExpr = Eval.eval (pairEnv s t) sourceExpr := by
            cases reversed with
            | false => exact ((valueEq_true sourceExpr targetExpr (pairEnv s t)).mp (found.down (pairEnv s t) related)).symm
            | true => exact (valueEq_true targetExpr sourceExpr (pairEnv s t)).mp (found.down (pairEnv s t) related)
          simpa [sourceExpr, targetExpr, Eval.eval, pair_lookup_left, SymbolicView.lookup_right] using equal⟩
      exact (trySide left right false).orElse fun _ => trySide right left true
    else exact none

/-- Reuse a source memory access when the supplied mapping equates it to a target slot. -/
def directAccessInput (p : Problem) {iw vw : Nat}
    (memory : Expr p.source (.array iw vw)) (address : Expr p.source (.bv iw)) :
    Option (Construction.CheckedExpr p.mapping.val.Relates (.select iw vw memory address)) :=
  (slotsOfSort (.bv vw) p.target).findSome? fun target =>
    let access : Expr p.source (.bv vw) := .select iw vw memory address
    let targetExpr : Expr (p.source ++ p.target) (.bv vw) := .var (rightVar p.source target)
    let needle := valueEq (access.rename leftVar) targetExpr
    match Construction.findBindingConjunct needle p.mapping.val.constraint with
    | none =>
        let reversed := valueEq targetExpr (access.rename leftVar)
        match Construction.findBindingConjunct reversed p.mapping.val.constraint with
        | none => none
        | some found => some ⟨.var target, by
            intro source guest related
            have h := (valueEq_true targetExpr (access.rename leftVar) (pairEnv source guest)).mp
              (found.down (pairEnv source guest) related)
            rw [eval_left] at h
            simpa only [targetExpr, access, Eval.eval, SymbolicView.lookup_right] using h⟩
    | some found => some ⟨.var target, by
        intro source guest related
        have h := (valueEq_true (access.rename leftVar) targetExpr (pairEnv source guest)).mp
          (found.down (pairEnv source guest) related)
        rw [eval_left] at h
        simpa only [targetExpr, access, Eval.eval, SymbolicView.lookup_right] using h.symm⟩

/-- The source edge represented by a queued item. -/
def WorkItem.edge {p : Problem} (item : WorkItem p) : { e // e ∈ p.edges } := by
  refine ⟨p.boundedEdge item.candidate.1.val.edge, ?_⟩
  apply List.mem_map.mpr
  refine ⟨item.candidate.1.val.edge, ?_, rfl⟩
  exact List.mem_map.mpr ⟨item.candidate.1.val, item.candidate.1.property, rfl⟩

/-- Read a control variable fixed by the path's existing condition. -/
def controlInput (p : Problem) (item : WorkItem p) {sort : TermSort} (source : Var p.source sort) :
    Option (Construction.CheckedExpr (PathRelates p item.prior.guard) (.var source)) := by
  cases sort with
  | bv width =>
    exact (slotsOfSort (.bv width) p.controlCtx).findSome? fun control =>
      match matchExpr (p.controlView control) (.var source) with
      | none => none
      | some _ =>
        match item.candidate.1.val.sourceControl control with
        | .bvLit _ value =>
          let needle := valueEq (.var source) (.bvLit width value)
          match Construction.findBoolConjunct needle item.prior.guard with
          | none => none
          | some found => some ⟨.bvLit width value, by
              intro s t related
              have h := (valueEq_true (.var source) (.bvLit width value) s).mp (found.down s related.2)
              simpa [Eval.eval] using h.symm⟩
        | _ => none
  | bool =>
    exact (slotsOfSort .bool p.controlCtx).findSome? fun control =>
      match matchExpr (p.controlView control) (.var source) with
      | none => none
      | some _ =>
        match item.candidate.1.val.sourceControl control with
        | .boolLit value =>
          let needle := valueEq (.var source) (.boolLit value)
          match Construction.findBoolConjunct needle item.prior.guard with
          | none => none
          | some found => some ⟨.boolLit value, by
              intro s t related
              have h := (valueEq_true (.var source) (.boolLit value) s).mp (found.down s related.2)
              simpa [Eval.eval] using h.symm⟩
        | _ => none
  | _ => exact none

/-- Find a fixed input directly in the guard, stopping at the first match. -/
private def fixedInput {Γ T : Ctx} (guard : Expr Γ .bool) {sort : TermSort}
    (source : Var Γ sort) :
    Option (Construction.CheckedExpr (fun s (_ : Env T) => Eval.evalBool s guard = true)
      (.var source)) := by
  match guard with
  | .boolAnd left right =>
      match fixedInput (T := T) left source with
      | some input =>
          exact some ⟨input.val, by
            intro s t h
            have both : Eval.evalBool s left = true ∧ Eval.evalBool s right = true := by
              simpa [Eval.evalBool, Eval.eval] using h
            exact input.property s t both.1⟩
      | none =>
          exact (fixedInput (T := T) right source).map fun input => ⟨input.val, by
            intro s t h
            have both : Eval.evalBool s left = true ∧ Eval.evalBool s right = true := by
              simpa [Eval.evalBool, Eval.eval] using h
            exact input.property s t both.2⟩
  | .eqBv width left (.bvLit _ value) =>
      cases sort with
      | bv sourceWidth =>
          if sameWidth : width = sourceWidth then
            subst width
            match matchExpr left (.var source) with
            | some same =>
                exact some ⟨.bvLit sourceWidth value, by
                  intro s t related
                  have equal := eq_of_heq same.down
                  subst left
                  have h := (valueEq_true (.var source) (.bvLit sourceWidth value) s).mp related
                  simpa [Eval.eval] using h.symm⟩
            | none => exact none
          else exact none
      | _ => exact none
  | _ => exact none
termination_by sizeOf guard

/-- A guard fact indexed by its source slot. Proofs are kept outside the table. -/
private structure FixedFact (Γ : Ctx) where
  width : Nat
  source : Var Γ (.bv width)
  value : Nat

private def FixedFact.Holds (entry : FixedFact Γ) (env : Env Γ) : Prop :=
  Env.lookup env entry.source = BitVec.ofNat entry.width entry.value

private structure FixedIndex (facts : Expr Γ .bool) where
  entries : Std.HashMap Nat (FixedFact Γ)
  sound : ∀ (key : Nat) (entry : FixedFact Γ), entries[key]? = some entry → ∀ env,
    Eval.evalBool env facts = true → entry.Holds env
  keyed : ∀ (key : Nat) (entry : FixedFact Γ), entries[key]? = some entry →
    slotIndex entry.source = key

/-- Extend the guard without rebuilding the table or its entries. -/
private def FixedIndex.strengthen {facts next : Expr Γ .bool} (index : FixedIndex facts)
    (implies : ∀ env, Eval.evalBool env next = true → Eval.evalBool env facts = true) :
    FixedIndex next :=
  ⟨index.entries, fun key entry found env valid => index.sound key entry found env (implies env valid), index.keyed⟩

/-- Add the literal equalities in a newly available fact. -/
private def FixedIndex.addFact {facts : Expr Γ .bool} (index : FixedIndex facts)
    (fact : Expr Γ .bool) (implies : ∀ env, Eval.evalBool env facts = true → Eval.evalBool env fact = true) :
    FixedIndex facts := by
  match fact with
  | .boolAnd left right =>
      have leftProof : ∀ env, Eval.evalBool env facts = true → Eval.evalBool env left = true := by
        intro env valid
        have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
          simpa [Eval.evalBool, Eval.eval] using implies env valid
        exact both.1
      have rightProof : ∀ env, Eval.evalBool env facts = true → Eval.evalBool env right = true := by
        intro env valid
        have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
          simpa [Eval.evalBool, Eval.eval] using implies env valid
        exact both.2
      exact (index.addFact left leftProof).addFact right rightProof
  | .eqBv width (.var source) (.bvLit _ value) =>
      let entry : FixedFact Γ := ⟨width, source, value⟩
      let key := slotIndex source
      if index.entries.contains key then
        exact index
      else
        refine ⟨index.entries.insert key entry, ?_, ?_⟩
        intro foundKey foundEntry found env valid
        by_cases same : foundKey = key
        · subst foundKey
          have equal : foundEntry = entry := by
            symm
            simpa using found
          subst foundEntry
          have result := (valueEq_true (.var source) (.bvLit width value) env).mp (by
            simpa [valueEq] using implies env valid)
          simpa [FixedFact.Holds, Eval.eval, entry] using result
        · have old : index.entries[foundKey]? = some foundEntry := by
            simpa [Std.HashMap.getElem?_insert, same, Ne.symm same] using found
          exact index.sound foundKey foundEntry old env valid
        · intro foundKey foundEntry found
          by_cases same : foundKey = key
          · subst foundKey
            have equal : foundEntry = entry := by
              symm
              simpa using found
            subst foundEntry
            rfl
          · have old : index.entries[foundKey]? = some foundEntry := by
              simpa [Std.HashMap.getElem?_insert, same, Ne.symm same] using found
            exact index.keyed foundKey foundEntry old
  | _ => exact index
termination_by sizeOf fact

private def FixedIndex.init (facts : Expr Γ .bool) : FixedIndex facts :=
  (FixedIndex.mk {} (by simp) (by simp)).addFact facts (fun _ h => h)

private def FixedIndex.push {facts : Expr Γ .bool} (index : FixedIndex facts)
    (fact : Expr Γ .bool) : FixedIndex (.boolAnd facts fact) := by
  let strengthened := index.strengthen (next := .boolAnd facts fact) (by
    intro env h
    have both : Eval.evalBool env facts = true ∧ Eval.evalBool env fact = true := by
      simpa [Eval.evalBool, Eval.eval] using h
    exact both.1)
  exact strengthened.addFact fact (by
    intro env h
    have both : Eval.evalBool env facts = true ∧ Eval.evalBool env fact = true := by
      simpa [Eval.evalBool, Eval.eval] using h
    exact both.2)

private def FixedIndex.read {facts : Expr Γ .bool} (index : FixedIndex facts) {sort : TermSort}
    (source : Var Γ sort) : Option (Construction.CheckedExpr
      (fun s (_ : Env T) => Eval.evalBool s facts = true) (.var source)) := by
  cases sort with
  | bv width =>
      match found : index.entries[slotIndex source]? with
      | none => exact none
      | some entry =>
        if sameWidth : entry.width = width then
          cases entry with
          | mk entryWidth entrySource value =>
            simp only at sameWidth
            subst entryWidth
            have sameSource : entrySource = source := slotIndex_injective entrySource source
              (index.keyed (slotIndex source) ⟨width, entrySource, value⟩ found)
            subst entrySource
            exact some ⟨.bvLit width value, by
              intro s t valid
              have result := index.sound (slotIndex source) ⟨width, source, value⟩ found s valid
              simpa [FixedFact.Holds, Eval.eval] using result.symm⟩
        else exact none
  | _ => exact none

/-- Read a literal fixed by the existing path condition. -/
def pathInput (p : Problem) (item : WorkItem p) {sort : TermSort} (source : Var p.source sort) :
    Option (Construction.CheckedExpr (PathRelates p item.prior.guard) (.var source)) :=
  (fixedInput (T := p.target) item.prior.guard source).map fun input =>
    ⟨input.val, fun s t related => input.property s t related.2⟩

/-- Evaluate an address only when the existing path fixes every input it uses. -/
private def fixedAddress {Γ : Ctx} (guard : Expr Γ .bool) (index : FixedIndex guard) {width : Nat}
    (address : Expr Γ (.bv width)) :
    Option (Σ value : BitVec width, PLift (∀ source,
      Eval.evalBool source guard = true → Eval.eval source address = value)) := do
  let reads : Construction.InputReads (fun source (_ : Env []) =>
      Eval.evalBool source guard = true) := { read := index.read }
  let checked ← (Construction.constructExpr reads address).toOption
  let value := Eval.eval .nil checked.val
  return ⟨value, ⟨fun source atPath => (checked.property source .nil atPath).symm⟩⟩

/-- Search the most recently added scoped facts first. -/
private def findRecentConjunct (needle : Expr Γ .bool) (facts : Expr Γ .bool) :
    Option (PLift (∀ env, Eval.evalBool env facts = true → Eval.evalBool env needle = true)) :=
  match matchExpr facts needle with
  | some same => some ⟨by intro env h; cases same.down; exact h⟩
  | none =>
    match facts with
    | .boolAnd left right =>
      match findRecentConjunct needle right with
      | some found => some ⟨by
          intro env h
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using h
          exact found.down env both.2⟩
      | none => (findRecentConjunct needle left).map fun found => ⟨by
          intro env h
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using h
          exact found.down env both.1⟩
    | _ => none
termination_by sizeOf facts

/-- Find a Boolean fact in a constraint, using known path facts to select
    disjunctions. Every successful lookup carries its own implication proof. -/
private def findUnderPath (needle facts : Expr Γ .bool) (expression : Expr Γ .bool) :
    Option (PLift (∀ env, Eval.evalBool env facts = true →
      Eval.evalBool env expression = true → Eval.evalBool env needle = true)) :=
  match matchExpr expression needle with
  | some same => some ⟨by intro env _ valid; cases same.down; exact valid⟩
  | none =>
    match expression with
    | .boolAnd left right =>
      match findUnderPath needle facts left with
      | some found => some ⟨by
          intro env path valid
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using valid
          exact found.down env path both.1⟩
      | none => (findUnderPath needle facts right).map fun found => ⟨by
          intro env path valid
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using valid
          exact found.down env path both.2⟩
    | .boolOr left right =>
      match findRecentConjunct (.boolNot left) facts with
      | some excludes => (findUnderPath needle facts right).map fun found => ⟨by
          intro env path valid
          have falseLeft : Eval.eval env left = false := by
            have h := excludes.down env path
            simpa [Eval.evalBool, Eval.eval] using h
          have trueRight : Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval, falseLeft] using valid
          exact found.down env path trueRight⟩
      | none => none
    | _ => none
termination_by sizeOf expression

private def findValidUnderPath (needle facts : Expr Γ .bool) : (constraints : Constraints Γ) →
    Option (PLift (∀ env, Eval.evalBool env facts = true → constraints.Holds env →
      Eval.evalBool env needle = true))
  | .atom expression => findUnderPath needle facts expression
  | .and left right =>
    match findValidUnderPath needle facts left with
    | some found => some ⟨fun env path valid => found.down env path valid.1⟩
    | none => (findValidUnderPath needle facts right).map fun found =>
      ⟨fun env path valid => found.down env path valid.2⟩
  | .forallBv _ _ _ => none

/-- A non-wrapping symbolic interval disjoint from a concrete interval. -/
private def windowConstraint (pointer : Expr Γ (.bv 64)) (width lo hi : Nat) : Expr Γ .bool :=
  let start := Expr.zeroExt 64 1 pointer
  .boolOr (.bvUle 65 (.bvBin .add 65 start (.bvLit 65 width)) (.bvLit 65 lo))
    (.bvUle 65 (.bvLit 65 hi) start)

private theorem windowConstraint_sound (pointer : Expr Γ (.bv 64)) (width lo hi : Nat)
    (env : Env Γ) (widthBound : width < 2^64) (loBound : lo < 2^65)
    (hiBound : hi < 2^65) :
    Eval.evalBool env (windowConstraint pointer width lo hi) = true ↔
      (Eval.eval env pointer).toNat + width ≤ lo ∨ hi ≤ (Eval.eval env pointer).toNat := by
  have pointerBound := (Eval.eval env pointer).isLt
  have wideBound : (Eval.eval env pointer).toNat < 2^65 := by omega
  have sumBound : (Eval.eval env pointer).toNat + width < 2^65 := by omega
  have widthWide : width < 2^65 := by omega
  norm_num at wideBound sumBound widthWide loBound hiBound
  simp [windowConstraint, Eval.evalBool, Eval.eval, Eval.BvBinOp.apply, BitVec.ule,
    BitVec.toNat_add, BitVec.toNat_setWidth, BitVec.toNat_ofNat,
    Nat.mod_eq_of_lt wideBound, Nat.mod_eq_of_lt sumBound,
    Nat.mod_eq_of_lt widthWide, Nat.mod_eq_of_lt loBound, Nat.mod_eq_of_lt hiBound]

omit [FPInterpretation] in
private theorem offset_ne_of_window (pointer : BitVec 64) (offset width lo hi : Nat)
    (point : BitVec 64) (offsetWidth : offset < width) (offsetPoint : offset ≤ point.toNat)
    (offsetBound : offset < 2^64) (inside : lo ≤ point.toNat ∧ point.toNat < hi)
    (apart : pointer.toNat + width ≤ lo ∨ hi ≤ pointer.toNat) :
    pointer + BitVec.ofNat 64 offset ≠ point := by
  intro same
  have hn := congrArg BitVec.toNat same
  simp only [BitVec.toNat_add, BitVec.toNat_ofNat, Nat.mod_eq_of_lt offsetBound] at hn
  have hp := pointer.isLt
  have hq := point.isLt
  omega

/-- Candidate interval bounds; each candidate is checked against the actual
    mapping before its implications are used. -/
private def parseWindow : Expr Γ .bool → Option (Nat × Nat × Nat)
  | .boolOr (.bvUle _ (.bvBin .add _ _ (.bvLit _ width)) (.bvLit _ lo))
      (.bvUle _ (.bvLit _ hi) _) => some (width, lo, hi)
  | _ => none

private def windowCandidatesBool : Expr Γ .bool → List (Nat × Nat × Nat)
  | .boolAnd left right => windowCandidatesBool left ++ windowCandidatesBool right
  | .boolOr left right =>
      match parseWindow (.boolOr left right) with
      | some bounds => [bounds]
      | none => windowCandidatesBool left ++ windowCandidatesBool right
  | _ => []
termination_by expression => sizeOf expression

private def windowCandidates : Constraints Γ → List (Nat × Nat × Nat)
  | .atom expression => windowCandidatesBool expression
  | .and left right => windowCandidates left ++ windowCandidates right
  | .forallBv _ _ _ => []

/-- A symbolic read offset cannot alias a fixed write when the supplied
    constraints place its containing interval outside the write interval. -/
private def windowDifferent {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (pointer : Expr Γ (.bv 64)) (offset : Nat) (point : BitVec 64) :
    Option (PLift (∀ source, validState.Holds source →
      Eval.evalBool source guard = true →
      Eval.eval source pointer + BitVec.ofNat 64 offset ≠ point)) :=
  candidates.findSome? fun (width, lo, hi) => do
    if offsetWidth : offset < width then
      if offsetPoint : offset ≤ point.toNat then
        if offsetBound : offset < 2^64 then
          if widthBound : width < 2^64 then
            if loBound : lo < 2^65 then
              if hiBound : hi < 2^65 then
                if inside : lo ≤ point.toNat ∧ point.toNat < hi then
                  let found ← findValidUnderPath (windowConstraint pointer width lo hi)
                    guard validState
                  some ⟨by
                    intro source valid path
                    have apart := (windowConstraint_sound pointer width lo hi source
                      widthBound loBound hiBound).mp (found.down source path valid)
                    exact offset_ne_of_window (Eval.eval source pointer) offset width lo hi point
                      offsetWidth offsetPoint offsetBound inside apart⟩
                else none
              else none
            else none
          else none
        else none
      else none
    else none

/-- Flatten literal offsets while preserving the actual bit-vector address. -/
private structure OffsetAddress (address : Expr Γ (.bv 64)) where
  base : Expr Γ (.bv 64)
  offset : Nat
  correct : ∀ env, Eval.eval env address = Eval.eval env base + BitVec.ofNat 64 offset

private def offsetAddress : (address : Expr Γ (.bv 64)) → OffsetAddress address
  | .bvBin op _ inner rhs =>
      match op with
      | .add =>
        match rhs with
        | .bvLit _ offset =>
          let priorOffset := offsetAddress inner
          ⟨priorOffset.base, priorOffset.offset + offset, by
            intro env
            simp [Eval.eval, Eval.BvBinOp.apply, priorOffset.correct env, BitVec.ofNat_add,
              BitVec.add_assoc]⟩
        | other => ⟨.bvBin .add 64 inner other, 0, by intro env; simp⟩
      | other => ⟨.bvBin other 64 inner rhs, 0, by intro env; simp⟩
  | address => ⟨address, 0, by intro env; simp⟩
termination_by address => sizeOf address

/-- Use an interval fact to show a symbolic offset avoids a fixed write. -/
private def intervalAccessDifferent {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (index : FixedIndex guard) {iw : Nat} (address written : Expr Γ (.bv iw)) :
    Option (PLift (∀ source, validState.Holds source →
      Eval.evalBool source guard = true →
      Eval.eval source address ≠ Eval.eval source written)) := by
  if sameWidth : iw = 64 then
    subst iw
    let flat := offsetAddress address
    match fixedAddress guard index written with
    | none => exact none
    | some ⟨point, writeProof⟩ =>
        match windowDifferent validState guard candidates flat.base flat.offset point with
        | none => exact none
        | some separated =>
            exact some ⟨by
              intro source valid atPath
              have different := separated.down source valid atPath
              rw [flat.correct source, writeProof.down source atPath]
              exact different⟩
  else exact none

omit [FPInterpretation] in
/-- A translated address inside one non-wrapping region cannot equal a point
    outside that region. -/
private theorem region_ne (guest : BitVec 64) (guestStart hostStart size : Nat) (point : BitVec 64)
    (hostBound : hostStart + size ≤ 2^64)
    (guestInside : guestStart ≤ guest.toNat ∧ guest.toNat < guestStart + size)
    (pointOutside : point.toNat < hostStart ∨ hostStart + size ≤ point.toNat) :
    BitVec.ofNat 64 hostStart + (guest - BitVec.ofNat 64 guestStart) ≠ point := by
  have hg := guest.isLt
  have hp := point.isLt
  have guestStartBound : guestStart < 2^64 := by omega
  have hostStartBound : hostStart < 2^64 := by omega
  intro same
  have hn := congrArg BitVec.toNat same
  simp only [BitVec.toNat_add, BitVec.toNat_sub, BitVec.toNat_ofNat,
    Nat.mod_eq_of_lt guestStartBound, Nat.mod_eq_of_lt hostStartBound] at hn
  omega

/-- Recognize a guarded affine region access and prove it avoids a fixed write. -/
private def regionAccessDifferent {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (index : FixedIndex guard) {iw : Nat} (address written : Expr Γ (.bv iw)) :
    Option (PLift (∀ source, validState.Holds source →
      Eval.evalBool source guard = true →
      Eval.eval source address ≠ Eval.eval source written)) := by
  if sameWidth : iw = 64 then
    subst iw
    match address with
    | .bvBin .add _ (.bvLit _ hostStart) (.bvBin .sub _ guest (.bvLit _ guestStart)) =>
        match fixedAddress guard index written with
        | none => exact none
        | some ⟨point, writeProof⟩ =>
          exact candidates.findSome? fun (_, lo, hi) => do
            if hostStart = lo then
              if nonempty : lo < hi then
                let size := hi - lo
                if hostBound : hostStart + size ≤ 2^64 then
                  if guestBound : guestStart + size ≤ 2^64 then
                    if outside : point.toNat < hostStart ∨ hostStart + size ≤ point.toNat then
                      let low ← Construction.findBoolConjunct
                        (.bvUle 64 (.bvLit 64 guestStart) guest) guard
                      let high ← Construction.findBoolConjunct
                        (.bvUle 64 guest (.bvLit 64 (guestStart + size - 1))) guard
                      some ⟨by
                        intro source _ atPath
                        have positive : 0 < size := by dsimp [size]; omega
                        have startBound : guestStart < 2^64 := by omega
                        have endBound : guestStart + size - 1 < 2^64 := by omega
                        norm_num at startBound endBound
                        have lower : guestStart ≤ (Eval.eval source guest).toNat := by
                          have h := low.down source atPath
                          simpa [Eval.evalBool, Eval.eval, BitVec.ule, BitVec.toNat_ofNat,
                            Nat.mod_eq_of_lt startBound] using h
                        have upper : (Eval.eval source guest).toNat < guestStart + size := by
                          have h := high.down source atPath
                          have le : (Eval.eval source guest).toNat ≤ guestStart + size - 1 := by
                            simpa [Eval.evalBool, Eval.eval, BitVec.ule, BitVec.toNat_ofNat,
                              Nat.mod_eq_of_lt endBound] using h
                          omega
                        have different := region_ne (Eval.eval source guest) guestStart hostStart size point
                          hostBound ⟨lower, upper⟩ outside
                        rw [writeProof.down source atPath]
                        simpa [Eval.eval, Eval.BvBinOp.apply] using different⟩
                    else none
                  else none
                else none
              else none
            else none
    | _ => exact none
  else exact none

/-- Drop a store from a read only when the path proves their addresses distinct. -/
private def simplifyAccess {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (index : FixedIndex guard) {iw vw : Nat} (memory : Expr Γ (.array iw vw)) (address : Expr Γ (.bv iw)) :
    Option (Construction.CheckedExpr
      (fun source target => source = target ∧ validState.Holds source ∧ Eval.evalBool source guard = true)
      (.select iw vw memory address)) := by
  match memory with
  | .store _ _ prior written value =>
      let needle := Expr.boolNot (.eqBv iw address written)
      let pathDifferent : Unit → Option (PLift (∀ source,
          validState.Holds source → Eval.evalBool source guard = true →
          Eval.eval source address ≠ Eval.eval source written)) := fun _ =>
        match Construction.findBoolConjunct needle guard with
        | some found => some ⟨by
            intro source _ atPath
            have h := found.down source atPath
            simpa [needle, Eval.evalBool, Eval.eval] using h⟩
        | none => (findValidUnderPath needle guard validState).map
            fun found => ⟨by
              intro source valid atPath
              have h := found.down source atPath valid
              simpa [needle, Eval.evalBool, Eval.eval] using h⟩
      let fixedDifferent : Unit → Option (PLift (∀ source,
          validState.Holds source → Eval.evalBool source guard = true →
          Eval.eval source address ≠ Eval.eval source written)) := fun _ => do
        let ⟨readAddress, readProof⟩ ← fixedAddress guard index address
        let ⟨writeAddress, writeProof⟩ ← fixedAddress guard index written
        if different : readAddress ≠ writeAddress then
          some ⟨by
            intro source _ atPath
            rw [readProof.down source atPath, writeProof.down source atPath]
            exact different⟩
        else none
      let intervalDifferent := fun (_ : Unit) => intervalAccessDifferent validState guard candidates index address written
      let regionDifferent := fun (_ : Unit) => regionAccessDifferent validState guard candidates index address written
      match (((fixedDifferent ()).orElse intervalDifferent).orElse regionDifferent).orElse pathDifferent with
      | none => exact none
      | some different =>
          match simplifyAccess validState guard candidates index prior address with
          | none =>
              exact some ⟨.select iw vw prior address, by
                intro source target ⟨rfl, valid, atPath⟩
                have ne := different.down source valid atPath
                simp [Eval.eval, Eval.memLoad, Eval.memStore, ne]⟩
          | some simplified =>
            exact some ⟨simplified.val, by
              intro source target related
              obtain ⟨rfl, valid, atPath⟩ := related
              have ne := different.down source valid atPath
              simp only [Eval.eval, Eval.memLoad, Eval.memStore, Mem.read_ofFn, ne, ↓reduceIte]
              have h := simplified.property source source ⟨rfl, valid, atPath⟩
              simpa only [Eval.eval, Eval.memLoad] using h⟩

  | _ => exact none

/-- Simplify a read whose memory and address have already been constructed. -/
private def simplifyConstructedAccess {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (index : FixedIndex guard) {iw vw : Nat}
    (memory : Expr Γ (.array iw vw)) (address : Expr Γ (.bv iw)) :
    Option (Construction.AccessRewrite
      (fun source target => source = target ∧ validState.Holds source ∧
        Eval.evalBool source guard = true) memory address) :=
  (simplifyAccess validState guard candidates index memory address).map fun checked =>
    ⟨checked.val, by
      intro source target ⟨rfl, valid, atPath⟩
      exact checked.property source source ⟨rfl, valid, atPath⟩⟩

/-- A normalized scope and the proof that its facts follow from the original scope. -/
private structure PreparedFacts (validState : Constraints Γ) (facts : Expr Γ .bool) where
  value : Expr Γ .bool
  index : FixedIndex value
  holds : ∀ source, validState.Holds source → Eval.evalBool source facts = true →
    Eval.evalBool source value = true

private structure NormalizeState (validState : Constraints Γ) (guard facts : Expr Γ .bool) where
  fixed : FixedIndex facts
  root : Option (PLift (∀ source, Eval.evalBool source facts = true → Eval.evalBool source guard = true))
  prepared : Thunk (Option (PreparedFacts validState facts))

/-- A reusable normalizer for one edge's fixed validity and path facts. -/
private structure Normalizer {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool) where
  rules : Construction.ReadRules (fun source target => source = target ∧ validState.Holds source)
  state : rules.State guard

private def Normalizer.run {Γ : Ctx} {validState : Constraints Γ} {guard : Expr Γ .bool}
    (normalizer : Normalizer validState guard) {sort : TermSort} (expression : Expr Γ sort) :
    Except (Construction.MissingInput Γ)
      (Construction.CheckedExpr
        (fun source target => source = target ∧ validState.Holds source ∧ Eval.evalBool source guard = true) expression) :=
  (Construction.constructExprScopedCore normalizer.rules guard normalizer.state expression).map fun checked =>
    ⟨checked.val, fun s t h => checked.property s t ⟨⟨h.1, h.2.1⟩, h.2.2⟩⟩

private def Normalizer.push {Γ : Ctx} {validState : Constraints Γ} {guard : Expr Γ .bool}
    (normalizer : Normalizer validState guard) (fact : Expr Γ .bool) :
    Normalizer validState (.boolAnd guard fact) :=
  ⟨normalizer.rules, normalizer.rules.push normalizer.state fact⟩

private def makeNormalizer {Γ : Ctx} (validState : Constraints Γ) (guard : Expr Γ .bool)
    (candidates : List (Nat × Nat × Nat)) (guardIndex : FixedIndex guard) :
    Normalizer validState guard := by
  let baseReads : Construction.InputReads
      (fun source target => source = target ∧ validState.Holds source ∧
        Eval.evalBool source guard = true) := {
    read := fun v => some ⟨.var v, by intro s t ⟨rfl, _⟩; rfl⟩
    postAccess := simplifyConstructedAccess validState guard candidates guardIndex }
  let prepare (facts : Expr Γ .bool)
      (root : Option (PLift (∀ source, Eval.evalBool source facts = true → Eval.evalBool source guard = true))) :
      Option (PreparedFacts validState facts) := do
    let originalPath ← root
    let firstFacts ← (Construction.constructExpr baseReads facts).toOption
    let firstIndex := FixedIndex.init firstFacts.val
    let branchReads : Construction.InputReads
        (fun source target => source = target ∧ validState.Holds source ∧
          Eval.evalBool source firstFacts.val = true) := {
      read := fun v => some ⟨.var v, by intro s t ⟨rfl, _⟩; rfl⟩
      postAccess := simplifyConstructedAccess validState firstFacts.val candidates firstIndex }
    let normalizedFacts ← (Construction.constructExpr branchReads firstFacts.val).toOption
    return ⟨normalizedFacts.val, FixedIndex.init normalizedFacts.val, by
      intro source valid atFacts
      have atPath := originalPath.down source atFacts
      have firstEq := firstFacts.property source source ⟨rfl, valid, atPath⟩
      have firstPath : Eval.evalBool source firstFacts.val = true := by
        simpa [Eval.evalBool, firstEq] using atFacts
      have factsEq := normalizedFacts.property source source ⟨rfl, valid, firstPath⟩
      simpa [Eval.evalBool, factsEq] using firstPath⟩
  let makeState (facts : Expr Γ .bool) (fixed : FixedIndex facts)
      (root : Option (PLift (∀ source, Eval.evalBool source facts = true → Eval.evalBool source guard = true))) :
      NormalizeState validState guard facts :=
    ⟨fixed, root, Thunk.mk (fun _ => prepare facts root)⟩
  let rules : Construction.ReadRules
      (fun source target => source = target ∧ validState.Holds source) := {
    State := NormalizeState validState guard
    init := fun facts => makeState facts (FixedIndex.init facts) (Construction.findBoolConjunct guard facts)
    push := fun {facts} state fact =>
      let root := state.root.map fun prior => ⟨by
        intro source both
        have left : Eval.evalBool source facts = true := by
          have h : Eval.evalBool source facts = true ∧ Eval.evalBool source fact = true := by
            simpa [Eval.evalBool, Eval.eval] using both
          exact h.1
        exact prior.down source left⟩
      makeState (.boolAnd facts fact) (state.fixed.push fact) root
    reads := fun {facts} state => {
      read := fun v => some ⟨.var v, by intro s t ⟨⟨rfl, _⟩, _⟩; rfl⟩
      postAccess := fun {iw vw} memory address =>
        let fallback : Unit → Option (Construction.AccessRewrite
            (Construction.ScopedRel (fun source target => source = target ∧ validState.Holds source) facts)
            memory address) := fun _ =>
          (simplifyConstructedAccess validState facts candidates state.fixed memory address).map fun checked =>
            ⟨checked.val, fun s t h => checked.property s t ⟨h.1.1, h.1.2, h.2⟩⟩
        match fallback () with
        | some checked => some checked
        | none =>
          let hasStore := match memory with | .store _ _ _ _ _ => true | _ => false
          if !hasStore then none else
          match state.prepared.get with
          | none => none
          | some normalized =>
            (simplifyConstructedAccess validState normalized.value candidates normalized.index memory address).map fun checked =>
              ⟨checked.val, by
                intro source target ⟨⟨same, valid⟩, atFacts⟩
                subst target
                exact checked.property source source ⟨rfl, valid, normalized.holds source valid atFacts⟩⟩ } }
  let rootState := makeState guard guardIndex (some ⟨fun _ h => h⟩)
  exact ⟨rules, rootState⟩

/-- Compare conjunctions one fact at a time. The caller retains a single
full-expression fallback when a fact needs context from another part. -/
private def matchNormalizedBool (p : Problem) (item : WorkItem p)
    (normalize : Normalizer p.spaces.sourceValid item.prior.guard)
    (a b : Expr p.source .bool) : Option (PLift (∀ source,
      p.spaces.sourceValid.Holds source → Eval.evalBool source item.prior.guard = true →
      (Eval.evalBool source a = true ↔ Eval.evalBool source b = true))) := by
  let fallback (left right : Expr p.source .bool) : Option (PLift (∀ source,
      p.spaces.sourceValid.Holds source → Eval.evalBool source item.prior.guard = true →
      (Eval.evalBool source left = true ↔ Eval.evalBool source right = true))) :=
    match matchExpr left right with
    | some same => some ⟨by intro source _ _; rw [eq_of_heq same.down]⟩
    | none => do
        let normalized ← (normalize.run left).toOption
        let same ← matchExpr normalized.val right
        return ⟨by
          intro source valid atPath
          have equal := normalized.property source source ⟨rfl, valid, atPath⟩
          rw [eq_of_heq same.down] at equal
          simp only [Eval.evalBool]
          rw [equal]⟩
  match a, b with
  | .boolAnd al ar, .boolAnd bl br =>
      let split : Option (PLift (∀ source,
          p.spaces.sourceValid.Holds source → Eval.evalBool source item.prior.guard = true →
          (Eval.evalBool source (.boolAnd al ar) = true ↔
            Eval.evalBool source (.boolAnd bl br) = true))) := do
        let left ← matchNormalizedBool p item normalize al bl
        let right ← matchNormalizedBool p item normalize ar br
        return ⟨by
          intro source valid atPath
          have hl := left.down source valid atPath
          have hr := right.down source valid atPath
          simpa only [Eval.evalBool, Eval.eval, Bool.and_eq_true] using and_congr hl hr⟩
      exact split
  | a, b => exact fallback a b
termination_by sizeOf a

/-- Compare constraints after normalizing their accesses under the current path. -/
private def matchNormalizedConstraints (p : Problem) (item : WorkItem p)
    (normalize : Normalizer p.spaces.sourceValid item.prior.guard) :
    (a b : Constraints p.source) → Option (PLift (∀ source,
      p.spaces.sourceValid.Holds source → Eval.evalBool source item.prior.guard = true →
      (a.Holds source ↔ b.Holds source)))
  | .atom a, .atom b =>
      match matchNormalizedBool p item normalize a b with
      | some same => some ⟨by
          intro source valid atPath
          exact same.down source valid atPath⟩
      | none =>
          let wasSplit := match a, b with
            | .boolAnd _ _, .boolAnd _ _ => true
            | _, _ => false
          if !wasSplit then none else do
            let normalized ← (normalize.run a).toOption
            let same ← matchExpr normalized.val b
            return ⟨by
              intro source valid atPath
              have equal := normalized.property source source ⟨rfl, valid, atPath⟩
              rw [eq_of_heq same.down] at equal
              simp only [Constraints.Holds, Eval.evalBool]
              rw [equal]⟩
  | .and a b, .and c d => do
      let left ← matchNormalizedConstraints p item normalize a c
      let right ← matchNormalizedConstraints p item normalize b d
      return ⟨by
        intro source valid atPath
        simp only [Constraints.Holds, left.down source valid atPath, right.down source valid atPath]⟩
  | a, b => do
      let same ← matchConstraints a b
      return ⟨by intro source _ _; rw [same.down]⟩

/-- Substitute and compare one validity fact at a time. -/
private def matchSubstitutedNormalizedBool (p : Problem) (item : WorkItem p)
    (normalize : Normalizer p.spaces.sourceValid item.prior.guard)
    (update : Subst p.source p.source) (allowOrFallback useScope : Bool) (fact : Expr p.source .bool) :
    Option (PLift (∀ source, p.spaces.sourceValid.Holds source →
      Eval.evalBool source item.prior.guard = true →
      (Eval.evalBool source (fact.subst update) = true ↔ Eval.evalBool source fact = true))) := by
  match fact with
  | .boolAnd left right =>
      let branchItem : WorkItem p :=
        ⟨item.candidate, ⟨.boolAnd item.prior.guard left, item.prior.update⟩⟩
      exact do
        let leftProof ← matchSubstitutedNormalizedBool p item normalize update allowOrFallback useScope left
        let rightProof ← (if useScope then matchSubstitutedNormalizedBool p branchItem (normalize.push left) update allowOrFallback true right
         else (matchSubstitutedNormalizedBool p item normalize update allowOrFallback false right).map fun proof => ⟨by
            intro source valid atBranch
            have atPath : Eval.evalBool source item.prior.guard = true := by
              have both : Eval.evalBool source item.prior.guard = true ∧ Eval.evalBool source left = true := by
                simpa [branchItem, Eval.evalBool, Eval.eval] using atBranch
              exact both.1
            exact proof.down source valid atPath⟩)
        return ⟨by
          intro source valid atPath
          have hl := leftProof.down source valid atPath
          have leftEq : Eval.eval source (left.subst update) = Eval.eval source left := by
            cases hnew : Eval.eval source (left.subst update) <;>
              cases hold : Eval.eval source left <;> simp_all [Eval.evalBool]
          cases hold : Eval.eval source left with
          | false =>
              simp only [Expr.subst, Eval.evalBool, Eval.eval, leftEq, hold, Bool.false_and]
          | true =>
              have atRight : Eval.evalBool source branchItem.prior.guard = true := by
                change Eval.evalBool source (.boolAnd item.prior.guard left) = true
                simpa [Eval.evalBool, Eval.eval, hold] using atPath
              have hr := rightProof.down source valid atRight
              simpa only [Expr.subst, Eval.evalBool, Eval.eval, leftEq, hold, Bool.true_and] using hr⟩
  | .boolOr left right =>
      let branchItem : WorkItem p :=
        ⟨item.candidate, ⟨.boolAnd item.prior.guard (.boolNot left), item.prior.update⟩⟩
      let split : Option (PLift (∀ source, p.spaces.sourceValid.Holds source →
          Eval.evalBool source item.prior.guard = true →
          (Eval.evalBool source ((Expr.boolOr left right).subst update) = true ↔
            Eval.evalBool source (.boolOr left right) = true))) := do
        let leftProof ← matchSubstitutedNormalizedBool p item normalize update false useScope left
        let rightProof ← (if useScope then matchSubstitutedNormalizedBool p branchItem (normalize.push (.boolNot left)) update false true right
         else (matchSubstitutedNormalizedBool p item normalize update false false right).map fun proof => ⟨by
            intro source valid atBranch
            have atPath : Eval.evalBool source item.prior.guard = true := by
              have both : Eval.evalBool source item.prior.guard = true ∧
                  Eval.evalBool source (.boolNot left) = true := by
                simpa [branchItem, Eval.evalBool, Eval.eval] using atBranch
              exact both.1
            exact proof.down source valid atPath⟩)
        return ⟨by
          intro source valid atPath
          have hl := leftProof.down source valid atPath
          have leftEq : Eval.eval source (left.subst update) = Eval.eval source left := by
            cases hnew : Eval.eval source (left.subst update) <;>
              cases hold : Eval.eval source left <;> simp_all [Eval.evalBool]
          cases hold : Eval.eval source left with
          | true =>
              simp only [Expr.subst, Eval.evalBool, Eval.eval, leftEq, hold, Bool.true_or]
          | false =>
              have atRight : Eval.evalBool source branchItem.prior.guard = true := by
                change Eval.evalBool source (.boolAnd item.prior.guard (.boolNot left)) = true
                simpa [Eval.evalBool, Eval.eval, hold] using atPath
              have hr := rightProof.down source valid atRight
              simpa only [Expr.subst, Eval.evalBool, Eval.eval, leftEq, hold, Bool.false_or] using hr⟩
      if allowOrFallback then
        exact split.orElse fun _ =>
          matchNormalizedBool p item normalize ((Expr.boolOr left right).subst update) (.boolOr left right)
      else exact split
  | fact => exact matchNormalizedBool p item normalize (fact.subst update) fact
termination_by sizeOf fact

/-- Check a substituted validity constraint without building its entire substitution. -/
private def matchSubstitutedNormalizedConstraints (p : Problem) (item : WorkItem p)
    (normalize : Normalizer p.spaces.sourceValid item.prior.guard)
    (update : Subst p.source p.source) : (validity : Constraints p.source) →
    Option (PLift (∀ source, p.spaces.sourceValid.Holds source →
      Eval.evalBool source item.prior.guard = true →
      ((validity.subst update).Holds source ↔ validity.Holds source)))
  | .atom fact =>
      let proof := (matchSubstitutedNormalizedBool p item normalize update true true fact).orElse fun _ =>
        matchSubstitutedNormalizedBool p item normalize update true false fact
      match proof with
      | some proof => some ⟨by
          intro source valid atPath
          exact proof.down source valid atPath⟩
      | none =>
          let wasSplit := match fact with
            | .boolAnd _ _ => true
            | _ => false
          if !wasSplit then none else do
            let normalized ← (normalize.run (fact.subst update)).toOption
            let same ← matchExpr normalized.val fact
            return ⟨by
              intro source valid atPath
              have equal := normalized.property source source ⟨rfl, valid, atPath⟩
              rw [eq_of_heq same.down] at equal
              simp only [Constraints.subst, Constraints.Holds, Eval.evalBool]
              rw [equal]⟩
  | .and left right => do
      let hl ← matchSubstitutedNormalizedConstraints p item normalize update left
      let hr ← matchSubstitutedNormalizedConstraints p item normalize update right
      return ⟨by
        intro source valid atPath
        simp only [Constraints.subst, Constraints.Holds, hl.down source valid atPath, hr.down source valid atPath]⟩
  | .forallBv name width body =>
      matchNormalizedConstraints p item normalize ((Constraints.forallBv name width body).subst update)
        (.forallBv name width body)

/-- An unchanged indexed correspondence makes the target array unchanged. -/
private def unchangedArray (p : Problem) (item : WorkItem p)
    (candidates : List (Nat × Nat × Nat)) (next : SymbolicLabel p.source)
    {iw vw : Nat} (target : Var p.target (.array iw vw)) :
    Option (PLift (∀ source before after,
      PathRelates p item.prior.guard source before →
      p.mapping.val.Relates (next.update.eval source) after →
      Env.lookup before target = Env.lookup after target)) := do
  let view ← findPointwiseClause p target p.mapping.val.constraint
  let decl : Decl := ⟨view.name, .bv iw⟩
  let weaken : Subst p.source (decl :: p.source) := fun v => .var (.there v)
  let indexedValid := p.spaces.sourceValid.subst weaken
  let indexedGuard := item.prior.guard.weaken decl
  let changed := view.value.subst (Constraints.liftSubst decl next.update.toSubst)
  let normalized ← ((makeNormalizer indexedValid indexedGuard candidates (FixedIndex.init indexedGuard)).run changed).toOption
  let same ← matchExpr normalized.val view.value
  return ⟨by
    intro source before after pre post
    apply Mem.ext
    intro index
    have evalWeak : Subst.eval weaken (.cons index source) = source := by
      apply SymbolicView.env_ext
      intro sort v
      rw [Subst.eval_lookup]
      rfl
    have indexedValidHolds : indexedValid.Holds (.cons index source) := by
      rw [Constraints.holds_subst, evalWeak]
      exact pre.1.1
    have indexedGuardHolds : Eval.evalBool (.cons index source) indexedGuard = true := by
      simpa [indexedGuard, Eval.evalBool, Expr.eval_weaken] using pre.2
    have normalizedEq := normalized.property (.cons index source) (.cons index source)
      ⟨rfl, indexedValidHolds, indexedGuardHolds⟩
    rw [eq_of_heq same.down] at normalizedEq
    have changedEq : Eval.eval (.cons index source) changed =
        Eval.eval (.cons index (next.update.eval source)) view.value := by
      rw [Expr.eval_subst, Constraints.eval_liftSubst, StateUpdate.eval_eq_subst_eval]
    calc
      Env.lookup before target index = Eval.eval (.cons index source) view.value :=
        view.agrees source before pre.1.2.2 index
      _ = Eval.eval (.cons index source) changed := normalizedEq
      _ = Eval.eval (.cons index (next.update.eval source)) view.value := changedEq
      _ = Env.lookup after target index := (view.agrees _ after post index).symm⟩

/-- Translate one actual source edge, preserving its result or mapping request. -/
def translateEdge (p : Problem) (item : WorkItem p) :
    Except (Option (PendingMapping p)) (TranslatedAlternative p item.prior.guard item.edge) := by
  let edge := item.edge
  let condition := item.prior.guard
  let candidates := windowCandidates p.spaces.sourceValid
  let guardIndex := FixedIndex.init condition
  let normalize : Normalizer p.spaces.sourceValid condition :=
    makeNormalizer p.spaces.sourceValid condition candidates guardIndex
  /- Recognize a source step that preserves the supplied boundary. -/
  let detectInvisible (edge : { edge // edge ∈ p.edges }) :
      Option (PLift (∀ s t, p.Boundary s t → p.Boundary (edge.val.label.update.eval s) t)) := by
    match matchSubstitutedConstraints (sourceUpdateSubst edge.val.label.update) p.mapping.val.constraint with
    | none => exact none
    | some sameMapping =>
        match matchSubstitutedConstraints edge.val.label.update.toSubst p.spaces.sourceValid with
        | none => exact none
        | some sameValid =>
            refine some ⟨?_⟩
            intro source target before
            have valid : (p.spaces.sourceValid.subst edge.val.label.update.toSubst).Holds source := by
              rw [sameValid.down]
              exact before.1
            rw [Constraints.holds_subst, StateUpdate.eval_eq_subst_eval] at valid
            have related : (p.postMapping edge.val).Holds (pairEnv source target) := by
              unfold Problem.postMapping
              rw [sameMapping.down]
              exact before.2.2
            exact ⟨valid, before.2.1, (p.postMapping_iff edge.val source target).mp related⟩
  /- Retained slot and update translation -/

  let retainedSlotAgrees (next : SymbolicLabel p.source) (sort : TermSort) (target : Var p.target sort)
      (view : Construction.CheckedExpr
        (fun t s => p.mapping.val.Relates s t) (.var target))
      (rhs : Construction.CheckedExpr (PathRelates p condition)
        (view.val.subst next.update.toSubst))
      (source : Env p.source) (targetBefore targetAfter : Env p.target)
      (before : PathRelates p condition source targetBefore)
      (after : p.mapping.val.Relates (next.update.eval source) targetAfter) :
      Eval.eval targetBefore rhs.val = Env.lookup targetAfter target := by
    rw [rhs.property source targetBefore before, Expr.eval_subst,
      StateUpdate.eval_eq_subst_eval]
    exact view.property targetAfter (next.update.eval source) after
  let reads : Construction.InputReads (PathRelates p condition) := {
    read := fun v =>
      match directSourceInput p v with
      | some input =>
          match input.val with
          | .var target =>
            dbg_trace s!"warning: source slot {slotIndex v} already maps to target slot {slotIndex target}; using it"
            some ⟨input.val, fun s t h => input.property s t h.1.2.2⟩
          | _ => some ⟨input.val, fun s t h => input.property s t h.1.2.2⟩
      | none => (controlInput p item v).orElse fun _ =>
          (guardIndex.read v).map fun input =>
            ⟨input.val, fun s t related => input.property s t related.2⟩
    readAccess := fun memory address =>
      (directAccessInput p memory address).map fun input =>
        ⟨input.val, fun s t h => input.property s t h.1.2.2⟩ }
  -- Build each requested retained RHS lazily from
  -- its actual source-side mapping and the source edge's update.
  let translateRetainedSlot (edge : SymbolicTransition Unit p.source) (next : SymbolicLabel p.source)
      (sort : TermSort) (target : Var p.target sort) :
      Except (MappingRequest p) (Σ value : Expr p.target sort, PLift (∀ source before after,
        PathRelates p condition source before → p.mapping.val.Relates (next.update.eval source) after →
        Eval.eval before value = Env.lookup after target)) := by
    let pack (view : Construction.CheckedExpr
        (fun t s => p.mapping.val.Relates s t) (.var target))
        (rhs : Construction.CheckedExpr (PathRelates p condition) (view.val.subst next.update.toSubst)) :
        Σ value : Expr p.target sort, PLift (∀ source before after,
          PathRelates p condition source before → p.mapping.val.Relates (next.update.eval source) after →
          Eval.eval before value = Env.lookup after target) :=
      ⟨rhs.val, ⟨retainedSlotAgrees next sort target view rhs⟩⟩
    match directTargetInput p target with
    | none =>
      match sort with
      | .array iw vw =>
        match unchangedArray p item candidates next target with
        | some unchanged =>
          exact .ok ⟨.var target, ⟨by
            intro source before after pre post
            simpa [Eval.eval] using unchanged.down source before after pre post⟩⟩
        | none => exact .error (.output edge ⟨.array iw vw, target⟩)
      | other => exact .error (.output edge ⟨other, target⟩)
    | some view =>
        let expression := view.val.subst next.update.toSubst
        match normalize.run expression with
        | .error _ =>
            match Construction.constructExpr reads expression with
            | .error missing => exact .error (.update edge ⟨sort, target⟩ missing)
            | .ok rhs => exact .ok (pack view rhs)
        | .ok normalized =>
            match matchExpr normalized.val view.val with
            | some same =>
                let rhs : Construction.CheckedExpr (PathRelates p condition) expression := ⟨.var target, by
                  intro source guest related
                  have unchanged := normalized.property source source ⟨rfl, related.1.1, related.2⟩
                  rw [eq_of_heq same.down] at unchanged
                  exact (view.property guest source related.1.2.2).symm.trans unchanged⟩
                exact .ok (pack view rhs)
            | none =>
                match Construction.constructExpr reads normalized.val with
                | .error missing => exact .error (.update edge ⟨sort, target⟩ missing)
                | .ok translated =>
                    let rhs : Construction.CheckedExpr (PathRelates p condition) expression := ⟨translated.val, by
                      intro source guest related
                      exact (translated.property source guest related).trans
                        (normalized.property source source ⟨rfl, related.1.1, related.2⟩)⟩
                    exact .ok (pack view rhs)

  -- Assemble all destination slots from their mapped source
  -- updates. Unsupported or missing mappings remain open.
  let rec translateRetainedUpdate (edge : SymbolicTransition Unit p.source)
      (next : SymbolicLabel p.source) (ctx : Ctx)
      (embed : {sort : TermSort} → Var ctx sort → Var p.target sort) :
      Except (MappingRequest p × List (RetainedOutput p condition next)) (Σ update : StateUpdate p.target ctx,
        PLift (∀ source targetBefore targetAfter,
          PathRelates p condition source targetBefore →
          p.mapping.val.Relates (next.update.eval source) targetAfter →
          ∀ {sort} (v : Var ctx sort),
            Env.lookup (update.eval targetBefore) v =
              Env.lookup targetAfter (embed v))) := by
    match ctx with
    | [] =>
        exact .ok ⟨.nil, ⟨by intro _ _ _ _ _ _ v; nomatch v⟩⟩
    | ⟨name, sort⟩ :: rest =>
        match translateRetainedSlot edge next sort (embed .here) with
        | .error request => exact .error (request, [])
        | .ok ⟨rhs, agrees⟩ =>
            match translateRetainedUpdate edge next rest (fun v => embed (.there v)) with
            | .error (request, outputs) =>
                exact .error (request, ⟨sort, embed .here, rhs, agrees.down⟩ :: outputs)
            | .ok ⟨tail, tailCorrect⟩ =>
                refine .ok ⟨.cons rhs tail, ⟨?_⟩⟩
                intro source targetBefore targetAfter before after slotSort v
                cases v with
                | here =>
                    exact agrees.down source targetBefore targetAfter before after
                | there v =>
                    exact tailCorrect.down source targetBefore targetAfter before after v
  let TranslatedStep := Fsoa.Compiler.TranslatedStep p
  let constructTranslatedStep (edge : SymbolicTransition Unit p.source)
      (next : SymbolicLabel p.source) : Except (Option (PendingMapping p)) (TranslatedStep condition next) := by
    -- Translate this source label using reads derived from the supplied mapping.

    match Construction.constructExpr reads next.guard with
    | .error missing => exact .error (some ⟨.guard edge missing, ⟨next, condition, none, []⟩⟩)
    | .ok translatedGuard =>
        have guard_correct (source : Env p.source) (target : Env p.target)
            (related : PathRelates p condition source target) :
            Eval.evalBool target translatedGuard.val = Eval.evalBool source next.guard :=
          translatedGuard.property source target related


        match translateRetainedUpdate edge next p.target (fun v => v) with
        | .error (request, outputs) =>
            exact .error (some ⟨request, ⟨next, condition, some translatedGuard, outputs⟩⟩)
        | .ok ⟨update, updateCorrect⟩ =>
            have update_agrees (source : Env p.source)
                (before after : Env p.target)
                (pre : PathRelates p condition source before)
                (post : p.mapping.val.Relates (next.update.eval source) after) :
                update.eval before = after := by
              apply SymbolicView.env_ext
              intro sort v
              exact updateCorrect.down source before after pre post v
            match matchSubstitutedNormalizedConstraints p item normalize next.update.toSubst
                p.spaces.sourceValid with
            | none => exact .error none
            | some preservedValid =>
                have endpoint_valid (source : Env p.source)
                    (valid : p.spaces.sourceValid.Holds source)
                    (atPath : Eval.evalBool source condition = true) :
                    p.spaces.sourceValid.Holds (next.update.eval source) := by
                  have h : (p.spaces.sourceValid.subst next.update.toSubst).Holds source :=
                    (preservedValid.down source valid atPath).mpr valid
                  rw [Constraints.holds_subst, StateUpdate.eval_eq_subst_eval] at h
                  exact h
                let emitted : SymbolicLabel p.target := ⟨translatedGuard.val, update⟩
                have transition_matches (source : Env p.source)
                    (before after : Env p.target)
                    (pre : PathRelates p condition source before)
                    (post : p.mapping.val.Relates (next.update.eval source) after) :
                    next.denotes source (next.update.eval source) ↔
                      emitted.denotes before after := by
                  simp only [SymbolicLabel.denotes]
                  change (Eval.evalBool source next.guard = true ∧ True) ↔
                    (Eval.evalBool before translatedGuard.val = true ∧ update.eval before = after)
                  rw [guard_correct source before pre, update_agrees source before after pre post]
                  simp
                have emitted_post (source : Env p.source) (before : Env p.target)
                    (pre : p.Boundary source before)
                    (atPath : Eval.evalBool source condition = true)
                    (valid : p.spaces.sourceValid.Holds (next.update.eval source)) :
                    p.Boundary (next.update.eval source) (emitted.update.eval before) := by
                  obtain ⟨after, targetValid, related, _⟩ :=
                    p.mapping.property.2.forward (next.update.eval source) valid
                  change p.Boundary (next.update.eval source) (update.eval before)
                  rw [update_agrees source before after ⟨pre, atPath⟩ related]
                  exact ⟨valid, targetValid, related⟩
                have step_both_ways (source : Env p.source) (before : Env p.target)
                    (pre : p.Boundary source before)
                    (atPath : Eval.evalBool source condition = true)
                    (valid : p.spaces.sourceValid.Holds (next.update.eval source)) :
                    next.denotes source (next.update.eval source) ↔
                      emitted.denotes before (emitted.update.eval before) := by
                  have post := emitted_post source before pre atPath valid
                  exact transition_matches source before (emitted.update.eval before)
                    ⟨pre, atPath⟩ post.2.2
                have proven_transition (source : Env p.source) (before : Env p.target)
                    (pre : p.Boundary source before)
                    (atPath : Eval.evalBool source condition = true) :
                    next.denotes source (next.update.eval source) ↔
                      emitted.denotes before (emitted.update.eval before) :=
                  step_both_ways source before pre atPath (endpoint_valid source pre.1 atPath)
                have proven_post (source : Env p.source) (before : Env p.target)
                    (pre : p.Boundary source before)
                    (atPath : Eval.evalBool source condition = true) :
                    p.Boundary (next.update.eval source) (emitted.update.eval before) :=
                  emitted_post source before pre atPath (endpoint_valid source pre.1 atPath)
                exact .ok ⟨emitted, ⟨proven_post, proven_transition⟩⟩
  /- Each guarded alternative either emits a target step or preserves the
     boundary silently. Failure to construct either result stays unsupported. -/
  let TranslatedAlternative := Fsoa.Compiler.TranslatedAlternative p
  let translateAlternative (edge : { e // e ∈ p.edges }) :
      Except (Option (PendingMapping p)) (TranslatedAlternative condition edge) := by
    match constructTranslatedStep edge.val edge.val.label with
    | .ok translated => exact .ok (.inl translated)
    | .error request =>
        match detectInvisible edge with
        | some preserves =>
            exact .ok (.inr ⟨fun source target _ before _ => preserves.down source target before⟩)
        | none => exact .error request
  exact translateAlternative edge

/-- Process only the entry wave. A successor is queued only after its
predecessor has actually translated; queued successors are not processed here. -/
def firstWave (p : Problem) : Frontier p := Id.run do
  let initial := entryWorklist p
  let mut result : Frontier p := ⟨{ initial with ready := WorkQueue.empty }, [], [], [], []⟩
  for item in initial.ready.toList do
    let edge := item.edge
    match translateEdge p item with
    | .ok translated =>
        result := { result with
          work := enqueueSuccessors p result.work item
          translated := ⟨item.prior.guard, edge, translated⟩ :: result.translated }
    | .error (some request) =>
        result := { result with requests := request :: result.requests, stalled := item :: result.stalled }
    | .error none =>
        result := { result with unfinished := edge.val :: result.unfinished, stalled := item :: result.stalled }
  return { result with
    translated := result.translated.reverse
    requests := result.requests.reverse
    unfinished := result.unfinished.reverse
    stalled := result.stalled.reverse }

/-- Recognize an entry containing an explicitly false conjunct. -/
def impossibleEntry (p : Problem) : Option (PLift (¬ p.EntryFeasible)) :=
  (Construction.findBoolConjunct (.boolLit false) (p.entry.formulaAt ())).map fun found =>
    ⟨by
      rintro ⟨⟨control, source⟩, entry, _⟩
      cases control
      have impossible := found.down source entry
      simp [Eval.evalBool, Eval.eval] at impossible⟩

/-- Begin compilation at the entry and retain all work from the first wave.
Further processing and final assembly remain to be implemented. -/
def compile (p : Problem) : Result p := by
  match impossibleEntry p with
  | some infeasible => exact .rejected (Rejection.infeasibleEntry p infeasible.down)
  | none =>
      let frontier := firstWave p
      match frontier.requests with
      | request :: requests =>
          exact .mappingRequest (request :: requests) frontier.translated frontier.unfinished frontier.work frontier.stalled
      | [] =>
          sorry

end Fsoa.Compiler
