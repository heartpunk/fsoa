module

public import Fsoa.SymbolicRelation
public import Fsoa.Compiler.Construction
public import Fsoa.TransitionMapping
public import Ayxg.LTS.QfAbv.Region

@[expose] public section

namespace Fsoa.Compiler
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

/-- Specialize AYXG's guard-justified index to the compiler's flat edges. -/
abbrev IndexedEdge (source control : Ctx) (view : SymbolicView source control) :=
  ControlIndex.IndexedEdge (SymbolicTransition.edgeSemantics (C := Unit)) view

/-- Existing edges without a more precise source index remain representable. -/
def IndexedEdge.unindexed {source control : Ctx} (view : SymbolicView source control)
    (edge : SymbolicTransition Unit source) : IndexedEdge source control view :=
  ⟨edge, view, fun _ _ => rfl⟩

/-- The explicit successor expression, in the edge's input state. -/
def IndexedEdge.successor {source control : Ctx} {view : SymbolicView source control}
    (edge : IndexedEdge source control view) : SymbolicView source control :=
  fun v => (view v).subst edge.edge.label.update.toSubst

/-- The actual start states are the image of the supplied initializer over
its input domain. This witness is semantic; it is not a graph walk or a
predicate inferred by the compiler from breakpoint addresses. -/
def initializerImage (init : I → Env Γ) (allowed : I → Prop) : Env Γ → Prop :=
  fun state => ∃ input, allowed input ∧ init input = state

/-- Fixed compiler input. Program control belongs to the source environment;
structural control is Unit. Edges may contain arbitrary cycles. Fixed external parameters
are instantiated before constructing this input (as in FILD's operand/RAM).
The symbolic relation is the supplied state mapping, not a candidate choice. -/
structure Problem where
  spaces : StateSpaces
  quotient : SourceQuotient spaces
  mapping : LosslessStateMapping spaces quotient
  /-- Symbolic program location, computed from the source state. -/
  controlCtx : Ctx
  controlView : SymbolicView spaces.source controlCtx
  /-- Fixed source region and program-point selectors, supplied together with
  the model. These are never chosen or strengthened by compilation. -/
  region : Region Unit spaces.source
  entry : Region Unit spaces.source
  exit : Region Unit spaces.source
  /-- Origin of initial states, independently of the program-point selector.
  Use an initializer image when the caller prepares the host state. -/
  entryOrigin : Env spaces.source → Prop := fun _ => True
  /-- Only actual initialized entry states need a valid source mapping. -/
  entryCovered : ∀ s, entry.Holds s → entryOrigin s.env → spaces.sourceValid.Holds s.env
  indexedEdges : List (IndexedEdge spaces.source controlCtx controlView)

/-- Binary-wide compiler data shared by multiple function targets. Keeping the
state spaces and lossless mapping here makes each target use the same fixed
source-to-target correspondence. -/
structure BinaryContext where
  spaces : StateSpaces
  quotient : SourceQuotient spaces
  mapping : LosslessStateMapping spaces quotient
  controlCtx : Ctx
  controlView : SymbolicView spaces.source controlCtx
  /-- Common source-state domain for every function entry in this binary. -/
  entryDomain : Region Unit spaces.source

/-- The invocation frame is bound once, even when the machine recurs.
    Exit selection never inspects the expected result. -/
structure Monitor (C : Type) (H I O : Ctx) where
  K : Ctx
  entry : Region C H
  capture : SymbolicView H K
  exit : Bool → Region C (H ++ K)
  input : SymbolicView H I
  output : SymbolicView (H ++ K) O

namespace Monitor
variable {C : Type} {H I O : Ctx} (m : Monitor C H I O)

def bound (start now : Env H) : Env (H ++ m.K) :=
  pairEnv now (Subst.eval m.capture start)

def matchedExit (start : Env H) (first : Bool) (now : Config C H) : Prop :=
  (m.exit first).Holds ⟨now.control, m.bound start now.env⟩

def readPacket (start finish : Env H) : Env I × Env O :=
  (Subst.eval m.input start, Subst.eval m.output (m.bound start finish))

end Monitor

/-- Function-specific selectors and extracted edges inside a shared binary
context. Constructing a problem from this record preserves the binary mapping. -/
structure FunctionTarget (binary : BinaryContext) where
  region : Region Unit binary.spaces.source
  entry : Region Unit binary.spaces.source
  exit : Region Unit binary.spaces.source
  entryOrigin : Env binary.spaces.source → Prop := fun _ => True
  entryCovered : ∀ s, entry.Holds s → binary.entryDomain.Holds s →
    entryOrigin s.env → binary.spaces.sourceValid.Holds s.env
  indexedEdges : List
    (IndexedEdge binary.spaces.source binary.controlCtx binary.controlView)

def BinaryContext.problem (binary : BinaryContext) (target : FunctionTarget binary) : Problem where
  spaces := binary.spaces
  quotient := binary.quotient
  mapping := binary.mapping
  controlCtx := binary.controlCtx
  controlView := binary.controlView
  region := target.region
  entry := target.entry.inter binary.entryDomain
  exit := target.exit
  entryOrigin := target.entryOrigin
  entryCovered := by
    intro s atEntry initialized
    obtain ⟨selected, admitted⟩ :=
      (Region.holds_inter_iff target.entry binary.entryDomain s).mp atEntry
    exact target.entryCovered s selected admitted initialized
  indexedEdges := target.indexedEdges

@[simp] theorem BinaryContext.problem_mapping (binary : BinaryContext)
    (target : FunctionTarget binary) :
    (binary.problem target).mapping = binary.mapping := rfl

abbrev Problem.source (p : Problem) : Ctx := p.spaces.source
abbrev Problem.target (p : Problem) : Ctx := p.spaces.target

/-- A matching program point starts a run only in an admitted initialized state. -/
def Problem.AtEntry (p : Problem) (state : Config Unit p.source) : Prop :=
  p.entry.Holds state ∧ p.entryOrigin state.env

def Problem.sourceEdges (p : Problem) : List (SymbolicTransition Unit p.source) :=
  p.indexedEdges.map ControlIndex.IndexedEdge.edge

/-- The supplied lossless mapping is interpreted on its fixed valid domains. -/
def Problem.Boundary (p : Problem) (s : Env p.source) (t : Env p.target) : Prop :=
  p.spaces.sourceValid.Holds s ∧ p.spaces.targetValid.Holds t ∧
    p.mapping.val.Relates s t

/-- Every valid boundary source has exactly one corresponding valid target.
This does not assert that a symbolic projection has been constructed. -/
theorem Problem.boundary_unique (p : Problem) (s : Env p.source)
    (valid : p.spaces.sourceValid.Holds s) : ∃! t, p.Boundary s t := by
  obtain ⟨t, targetValid, related, unique⟩ := p.mapping.property.2.forward s valid
  refine ⟨t, ⟨valid, targetValid, related⟩, ?_⟩
  intro t' h
  exact unique t' h.2.1 h.2.2

/-- Every admitted entry has exactly one state in the mapping's target domain. -/
theorem Problem.entry_boundary (p : Problem) (s : Config Unit p.source)
    (entry : p.AtEntry s) : ∃! t, p.Boundary s.env t :=
  p.boundary_unique s.env (p.entryCovered s entry.1 entry.2)

/-- The inverse is unique modulo the explicitly supplied source quotient. -/
theorem Problem.boundary_covered (p : Problem) (t : Env p.target)
    (valid : p.spaces.targetValid.Holds t) :
    ∃ s, p.Boundary s t ∧ ∀ s', p.Boundary s' t → p.quotient.Relates s' s := by
  obtain ⟨s, sourceValid, related, unique⟩ := p.mapping.property.2.backward t valid
  refine ⟨s, ⟨sourceValid, valid, related⟩, ?_⟩
  intro s' h
  exact unique s' h.1 h.2.2

/-- Input-read evidence is interpreted against the one supplied mapping.
The compiler must construct it; it is not another problem input. -/
abbrev Problem.inputs (p : Problem) := Construction.InputReads p.mapping.val.Relates

/-- Substitute a simultaneous source update while leaving the target state
symbolic. The target here is the potential post-state, not a new source slot. -/
def sourceUpdateSubst {S T : Ctx} (update : StateUpdate S S) : Subst (S ++ T) (S ++ T) :=
  SymbolicView.append
    (fun v => (update.toSubst v).rename leftVar)
    (fun v => .var (rightVar S v))

theorem eval_sourceUpdateSubst {S T : Ctx} (update : StateUpdate S S)
    (source : Env S) (target : Env T) :
    Subst.eval (sourceUpdateSubst update) (pairEnv source target) =
      pairEnv (update.eval source) target := by
  unfold sourceUpdateSubst
  rw [SymbolicView.eval_append, SymbolicView.eval_right]
  congr 1
  apply SymbolicView.env_ext
  intro sort v
  rw [Subst.eval_lookup, eval_left, StateUpdate.lookup_eval_eq_eval_toSubst]

/-- The actual supplied mapping after a source edge's simultaneous update.
The target half remains symbolic for subsequent target-update construction. -/
def Problem.postMapping (p : Problem) (edge : SymbolicTransition Unit p.source) :
    Constraints (p.source ++ p.target) :=
  p.mapping.val.constraint.subst (sourceUpdateSubst edge.label.update)

theorem Problem.postMapping_iff (p : Problem) (edge : SymbolicTransition Unit p.source)
    (source : Env p.source) (targetPost : Env p.target) :
    (p.postMapping edge).Holds (pairEnv source targetPost) ↔
      p.mapping.val.Relates (edge.label.update.eval source) targetPost := by
  rw [postMapping, Constraints.holds_subst, eval_sourceUpdateSubst]
  rfl

/-- Select execution inside the requested region, stopping at first exit.
Only the pre-state is restricted: crossing edges retain their entire update. -/
def Problem.boundedEdge (p : Problem) (edge : SymbolicTransition Unit p.source) :
    SymbolicTransition Unit p.source :=
  { edge with label :=
    { edge.label with guard := .boolAnd ((p.region.diff p.exit).formulaAt ()) edge.label.guard } }

/-- Preserve the supplied edge list and its order; no satisfiability pruning. -/
def Problem.edges (p : Problem) : List (SymbolicTransition Unit p.source) :=
  p.sourceEdges.map p.boundedEdge

/-- The supplied mapping at the current source path. -/
def PathRelates (p : Problem) (condition : Expr p.source .bool)
    (source : Env p.source) (target : Env p.target) : Prop :=
  p.Boundary source target ∧ Eval.evalBool source condition = true

/-- A translated label and its correspondence at the current path. -/
def TranslatedStep (p : Problem) (condition : Expr p.source .bool) (sourceLabel : SymbolicLabel p.source) :=
  { emitted : SymbolicLabel p.target //
    (∀ source before, p.Boundary source before → Eval.evalBool source condition = true →
      p.Boundary (sourceLabel.update.eval source) (emitted.update.eval before)) ∧
    (∀ source before, p.Boundary source before → Eval.evalBool source condition = true →
      (sourceLabel.denotes source (sourceLabel.update.eval source) ↔
        emitted.denotes before (emitted.update.eval before))) }

/-- An edge already translated, or proved silent at the boundary. -/
def TranslatedAlternative (p : Problem) (condition : Expr p.source .bool) (edge : { e // e ∈ p.edges }) :=
  Sum (TranslatedStep p condition edge.val.label)
    (PLift (∀ source target,
      Eval.evalBool source edge.val.label.guard = true →
      p.Boundary source target → Eval.evalBool source condition = true →
      p.Boundary (edge.val.label.update.eval source) target))

abbrev RetainedAlternative (p : Problem) :=
  Σ condition : Expr p.source .bool, Σ edge : { e // e ∈ p.edges }, TranslatedAlternative p condition edge

/-- The selected-region semantics changes only where an edge may start. -/
theorem Problem.boundedEdge_denotes (p : Problem) (edge : SymbolicTransition Unit p.source)
    (before after : Config Unit p.source) :
    SymbolicTransition.edgeSemantics.denotes (p.boundedEdge edge) before after ↔
      p.region.Holds before ∧ ¬ p.exit.Holds before ∧
        SymbolicTransition.edgeSemantics.denotes edge before after := by
  cases before with | mk control env =>
    cases control
    simp [Problem.boundedEdge, Region.Holds, Region.diff, SymbolicEdgeSemantics.denotes,
      SymbolicEdgeSemantics.nextConfig, SymbolicTransition.edgeSemantics, Eval.evalBool, Eval.eval,
      and_assoc, and_left_comm, and_comm]

abbrev SourceState (p : Problem) := Config Unit p.source

/-- A nonempty sequence of actual source edges. Composing a chunk substitutes
its earlier updates into later expressions; it does not invent input values. -/
structure SourceChunk (p : Problem) where
  head : { edge : SymbolicTransition Unit p.source // edge ∈ p.edges }
  tail : List { edge : SymbolicTransition Unit p.source // edge ∈ p.edges }
  /-- A symbolic path partition, as in the existing Chunk.guard interface. -/
  guard : Expr p.source .bool :=
    (SymbolicLabel.composeNonempty head.val.label (tail.map (fun e => e.val.label))).guard
  feasible : ∀ env, Eval.evalBool env guard = true → Eval.evalBool env
    (SymbolicLabel.composeNonempty head.val.label (tail.map (fun e => e.val.label))).guard = true :=
    by intro _ h; exact h

/-- Keep provenance with each emission. Two identical AYXG updates
    need not implement the same source execution. Only the labels run. -/
abbrev Program (p : Problem) := List (SymbolicLabel p.target × List (SourceChunk p))

def SourceChunk.label (chunk : SourceChunk p) : SymbolicLabel p.source :=
  { SymbolicLabel.composeNonempty chunk.head.val.label (chunk.tail.map (fun e => e.val.label)) with
    guard := chunk.guard }

/-- The existing per-edge pass is one particular construction plan. -/
def directChunks (p : Problem) : List (SourceChunk p) :=
  p.edges.attach.map (fun edge => { head := edge, tail := [] })

theorem directChunks_labels (p : Problem) :
    (directChunks p).map SourceChunk.label = p.edges.map (fun edge => edge.label) := by
  simp [directChunks, SourceChunk.label, SymbolicLabel.composeNonempty, List.map_map]

/-- Observation is the supplied mapping relation. At a valid boundary it has
exactly one valid target; no projection is assumed for other states. -/
def observe (p : Problem) (s : SourceState p) (t : Env p.target) : Prop :=
  p.mapping.val.Relates s.env t

def sourceStep (p : Problem) (s s' : SourceState p) : Prop :=
  ∃ edge ∈ p.edges, SymbolicTransition.edgeSemantics.denotes edge s s'

/-- Relate the bounded compiler input back to the supplied source edges. -/
theorem sourceStep_iff (p : Problem) (s s' : SourceState p) :
    sourceStep p s s' ↔ p.region.Holds s ∧ ¬ p.exit.Holds s ∧
      ∃ edge ∈ p.sourceEdges, SymbolicTransition.edgeSemantics.denotes edge s s' := by
  constructor
  · rintro ⟨bounded, member, step⟩
    change bounded ∈ p.sourceEdges.map p.boundedEdge at member
    obtain ⟨edge, rawMember, rfl⟩ := List.mem_map.mp member
    obtain ⟨inside, notExit, raw⟩ := (p.boundedEdge_denotes edge s s').1 step
    exact ⟨inside, notExit, edge, rawMember, raw⟩
  · rintro ⟨inside, notExit, edge, member, raw⟩
    exact ⟨p.boundedEdge edge, List.mem_map.mpr ⟨edge, member, rfl⟩,
      (p.boundedEdge_denotes edge s s').2 ⟨inside, notExit, raw⟩⟩

theorem source_stops_at_exit (p : Problem) {s s' : SourceState p} (atExit : p.exit.Holds s) :
    ¬ sourceStep p s s' := fun step => ((sourceStep_iff p s s').1 step).2.1 atExit

theorem source_stops_outside (p : Problem) {s s' : SourceState p} (outside : ¬ p.region.Holds s) :
    ¬ sourceStep p s s' := fun step => outside ((sourceStep_iff p s s').1 step).1

/-- No post-state restriction: boundary-crossing updates are preserved. -/
theorem source_preserves_crossing (p : Problem) {s s' : SourceState p}
    {edge : SymbolicTransition Unit p.source}
    (inside : p.region.Holds s) (notExit : ¬ p.exit.Holds s)
    (member : edge ∈ p.sourceEdges)
    (raw : SymbolicTransition.edgeSemantics.denotes edge s s') : sourceStep p s s' :=
  (sourceStep_iff p s s').2 ⟨inside, notExit, edge, member, raw⟩

def targetStep (p : Problem) (program : Program p) (t t' : Env p.target) : Prop :=
  ∃ emission ∈ program, emission.1.denotes t t'

/-- Reachability is a proof property, not an extra compiler input. -/
def Reachable (p : Problem) (s : SourceState p) : Prop :=
  ∃ initial, p.AtEntry initial ∧ SilentStar (sourceStep p) initial s

/-- The supplied mapping may determine an observation even outside its fixed
boundary validity domain. No existence or uniqueness is assumed there. -/
def Problem.Determines (p : Problem) (s : SourceState p) (t : Env p.target) : Prop :=
  p.mapping.val.Relates s.env t ∧
    ∀ other, p.mapping.val.Relates s.env other → other = t

/-- Uniqueness within the fixed target domain may hold even when the raw
relation also admits values outside that domain. -/
def Problem.DeterminesValid (p : Problem) (s : SourceState p) (t : Env p.target) : Prop :=
  p.spaces.targetValid.Holds t ∧ p.mapping.val.Relates s.env t ∧
    ∀ other, p.spaces.targetValid.Holds other →
      p.mapping.val.Relates s.env other → other = t

/-- Intermediate correspondences are proof metadata over the fixed state
spaces. They are produced by compilation, not supplied in the problem. -/
def IntermediateRelates (p : Problem)
    (stages : List (Constraints (p.source ++ p.target)))
    (s : SourceState p) (t : Env p.target) : Prop :=
  ∃ stage ∈ stages, stage.Holds (pairEnv s.env t)

abbrev ObservedSource (p : Problem) := SourceState p × Env p.target

def observedSourceStep (p : Problem)
    (stages : List (Constraints (p.source ++ p.target)))
    (before after : ObservedSource p) : Prop :=
  sourceStep p before.1 after.1 ∧ IntermediateRelates p stages before.1 before.2 ∧
    IntermediateRelates p stages after.1 after.2

/-- The prefix is proof metadata. Only actual bounded edges extend it.
    Its composed guard and update describe all initial valuations following it. -/
inductive OnPath (p : Problem) : SymbolicLabel p.source → SourceState p → Prop where
  | entry {s} : p.AtEntry s → OnPath p (.identity _) s
  | step {path} {s t : SourceState p} {e : SymbolicTransition Unit p.source} :
      OnPath p path s → e ∈ p.edges → e.label.denotes s.env t.env →
      OnPath p (path.compose e.label) t

/-- Can this particular guarded update change the retained reading on
    any initialized execution of this prefix? No caller-selected domain. -/
def affectsRetained (p : Problem) (stages : List (Constraints (p.source ++ p.target)))
    (path edge : SymbolicLabel p.source) : Prop :=
  ∃ (initial s t : SourceState p), ∃ x y, p.AtEntry initial ∧ path.denotes initial.env s.env ∧
    edge.denotes s.env t.env ∧ IntermediateRelates p stages s x ∧
    IntermediateRelates p stages t y ∧ x ≠ y

/-- Record completion in the execution view, never in a guest slot. -/
def atExit (p : Problem) (s : SourceState p) : Bool :=
  Eval.evalBool s.env (p.exit.formulaAt ())

/-- The same event rule is used on individual edges and inside emitted chunks. -/
def edgeEvent (p : Problem) (stages : List (Constraints (p.source ++ p.target)))
    (path edge : SymbolicLabel p.source) (finish : ObservedSource p)
    (event : Option (Bool × Env p.target)) : Prop :=
  match event with
  | none => atExit p finish.1 = false ∧ ¬ affectsRetained p stages path edge
  | some value => value = (atExit p finish.1, finish.2) ∧
      (atExit p finish.1 = true ∨ affectsRetained p stages path edge)

abbrev SourcePoint (p : Problem) := SymbolicLabel p.source × ObservedSource p

def sourceSystem (p : Problem) (stages : List (Constraints (p.source ++ p.target))) :
    Ayxg.LTS.System (SourcePoint p) (Bool × Env p.target) where
  Tr a event b :=
    ∃ e ∈ p.edges, b.1 = a.1.compose e.label ∧ e.label.denotes a.2.1.env b.2.1.env ∧
      IntermediateRelates p stages a.2.1 a.2.2 ∧ IntermediateRelates p stages b.2.1 b.2.2 ∧
      edgeEvent p stages a.1 e.label b.2 event

def observedRelation (p : Problem) (stages : List (Constraints (p.source ++ p.target)))
    (a : SourcePoint p) (b : Bool × Env p.target) : Prop :=
  OnPath p a.1 a.2.1 ∧ IntermediateRelates p stages a.2.1 a.2.2 ∧
    (atExit p a.2.1, a.2.2) = b

/-- Keep the actual ordered events. A silent edge contributes nothing,
    even when its update is needed by a later edge. -/
inductive ObservedChunkRun (p : Problem)
    (stages : List (Constraints (p.source ++ p.target))) :
    List (SymbolicLabel p.source) → SourcePoint p → List (Bool × Env p.target) →
      SourcePoint p → Prop where
  | nil (a) : ObservedChunkRun p stages [] a [] a
  | cons {a b c : SourcePoint p} {tail events event} {e : SymbolicTransition Unit p.source}
      (member : e ∈ p.edges) (next : b.1 = a.1.compose e.label)
      (step : e.label.denotes a.2.1.env b.2.1.env)
      (before : IntermediateRelates p stages a.2.1 a.2.2)
      (after : IntermediateRelates p stages b.2.1 b.2.2)
      (seen : edgeEvent p stages a.1 e.label b.2 event)
      (rest : ObservedChunkRun p stages tail b events c) :
      ObservedChunkRun p stages (e.label :: tail) a (event.toList ++ events) c

theorem OnPath.realized {p : Problem} {path s} (h : OnPath p path s) :
    ∃ initial, p.AtEntry initial ∧ path.denotes initial.env s.env := by
  induction h with
  | entry entry => exact ⟨_, entry, (SymbolicLabel.identity_denotes_iff _ _).2 rfl⟩
  | step _ _ step ih =>
    obtain ⟨initial, entry, run⟩ := ih
    exact ⟨initial, entry, (SymbolicLabel.compose_denotes_iff _ _ _ _).2 ⟨_, run, step⟩⟩

/-- Even an unchanged guest result cannot conceal a first exit. -/
theorem ObservedChunkRun.silent {p : Problem} {stages labels a events b}
    (run : ObservedChunkRun p stages labels a events b)
    (start : OnPath p a.1 a.2.1) (live : atExit p a.2.1 = false)
    (quiet : events = []) : atExit p b.2.1 = false ∧ a.2.2 = b.2.2 := by
  induction run with
  | nil => exact ⟨live, rfl⟩
  | @cons a b c tail events event e member next step before after seen rest ih =>
    cases event with
    | some => simp at quiet
    | none =>
      obtain ⟨initial, entry, path⟩ := start.realized
      have equal : a.2.2 = b.2.2 := by
        by_contra diff
        exact seen.2 ⟨initial, a.2.1, b.2.1, _, _, entry, path, step, before, after, diff⟩
      have mid : OnPath p b.1 b.2.1 := by
        rw [next]
        exact .step start member step
      obtain ⟨running, eq⟩ := ih mid seen.1 quiet
      exact ⟨running, equal.trans eq⟩

/-- One emitted edge can realize zero or one visible event. In particular
    two retained changes cannot cancel, and a matched exit cannot stutter. -/
def origin (p : Problem) (stages : List (Constraints (p.source ++ p.target)))
    (chunks : List (SourceChunk p)) (a : SourcePoint p)
    (event : Option (Bool × Env p.target)) (b : Bool × Env p.target) : Prop :=
  ∃ chunk ∈ chunks, Eval.evalBool a.2.1.env chunk.guard = true ∧
    ∃ path, let z : SourceState p := ⟨(), chunk.label.update.eval a.2.1.env⟩
            atExit p z = b.1 ∧ ObservedChunkRun p stages
              (chunk.head.val.label :: chunk.tail.map (fun e => e.val.label))
              a event.toList (path, z, b.2)

/-- Every enabled emission must have an origin at each live representative. -/
def SourceChunkOriginUsing (p : Problem) (program : Program p)
    (stages : List (Constraints (p.source ++ p.target))) : Prop :=
  ∀ emission ∈ program, ∀ a t, observedRelation p stages a (false, t) →
    Eval.evalBool t emission.1.guard = true →
    ∃ event done, origin p stages emission.2 a event (done, emission.1.update.eval t)

/-- Take all witnessed readings of the program, including all representatives.
    The bisimulation below checks them back against each individual source. -/
def targetSystem (p : Problem) (program : Program p)
    (stages : List (Constraints (p.source ++ p.target))) :
    Ayxg.LTS.System (Bool × Env p.target) (Bool × Env p.target) where
  Tr t event u := t.1 = false ∧ ∃ emission ∈ program, emission.1.denotes t.2 u.2 ∧
    ∃ a, observedRelation p stages a t ∧ origin p stages emission.2 a event u

theorem target_stops_at_exit {p : Problem} {program : Program p} {stages t event u} :
    ¬ (targetSystem p program stages).Tr (true, t) event u := by
  intro h
  exact Bool.noConfusion h.1

theorem target_silent {p : Problem} {program : Program p} {stages t u}
    (step : (targetSystem p program stages).Tr t none u) : t = u := by
  obtain ⟨live, _, _, _, a, ⟨path, _, rfl⟩, chunk, _, _, last, endFlag, run⟩ := step
  obtain ⟨running, same⟩ := run.silent path live rfl
  exact Prod.ext (live.trans (running.symm.trans endFlag)) same

/-- If all the recorded chunks return on this execution, no silent
    prefix with the same update can stand in for them. -/
theorem origin.exit_visible {p : Problem} {stages} {chunks : List (SourceChunk p)} {a : SourcePoint p} {done t}
    (path : OnPath p a.1 a.2.1) (live : atExit p a.2.1 = false)
    (returns : ∀ chunk ∈ chunks, Eval.evalBool a.2.1.env chunk.guard = true →
      p.exit.Holds ⟨(), chunk.label.update.eval a.2.1.env⟩) :
    ¬ origin p stages chunks a none (done, t) := by
  rintro ⟨chunk, member, enabled, _, _, run⟩
  have stopped : atExit p ⟨(), chunk.label.update.eval a.2.1.env⟩ = true :=
    returns chunk member enabled
  exact Bool.noConfusion (stopped.symm.trans (run.silent path live rfl).1)

/-- Behavioral matching for the intermediate correspondences produced by the
compiler. Construction provenance is the separate ProgramBuilt obligation. -/
def CorrectUsing (p : Problem) (program : Program p)
    (stages : List (Constraints (p.source ++ p.target))) : Prop :=
    (∀ s t, p.AtEntry s → p.Boundary s.env t → IntermediateRelates p stages s t) ∧
    (∀ s t, Reachable p s → IntermediateRelates p stages s t →
      p.spaces.sourceValid.Holds s.env → p.Boundary s.env t) ∧
    (∀ s t u, Reachable p s → IntermediateRelates p stages s t →
      p.DeterminesValid s u → t = u) ∧
    (∀ s t u, Reachable p s → IntermediateRelates p stages s t →
      p.Determines s u → t = u) ∧
    (∀ s t u, Reachable p s → IntermediateRelates p stages s t →
      IntermediateRelates p stages s u → t = u) ∧
    (∀ s t s', Reachable p s → IntermediateRelates p stages s t →
      sourceStep p s s' → ∃ t', IntermediateRelates p stages s' t') ∧
    (∀ s t, Reachable p s → (p.exit.Holds s ∨ ¬ p.region.Holds s) →
      IntermediateRelates p stages s t → p.Boundary s.env t) ∧
    (∀ a t, observedRelation p stages a (false, t) →
      ∀ emission ∈ program, ∀ u, emission.1.denotes t u →
        ∃ b event done, observedRelation p stages b (false, t) ∧
          origin p stages emission.2 b event (done, u)) ∧
    Ayxg.LTS.WeakBisimulation (sourceSystem p stages) (targetSystem p program stages)
      (observedRelation p stages)

/-- The requested entry is actually inhabited. -/
def Problem.EntryFeasible (p : Problem) : Prop :=
  ∃ s : SourceState p, p.AtEntry s

def Correct (p : Problem) (program : Program p) : Prop :=
  p.EntryFeasible ∧ ∃ stages, CorrectUsing p program stages

/-- A successful behavioral certificate cannot reinterpret a uniquely
determined retained observation at a reachable intermediate state. -/
theorem CorrectUsing.preserves_determined {p : Problem} {program : Program p}
    {stages : List (Constraints (p.source ++ p.target))}
    (correct : CorrectUsing p program stages) {s : SourceState p} {t u : Env p.target}
    (reachable : Reachable p s) (related : IntermediateRelates p stages s t)
    (determined : p.Determines s u) : t = u :=
  correct.2.2.2.1 s t u reachable related determined

/-- A certificate relates actual infinite silent runs in both directions,
    from every reachable source paired with its intermediate observation. -/
theorem CorrectUsing.divergence {p : Problem} {program : Program p}
    {stages : List (Constraints (p.source ++ p.target))}
    (correct : CorrectUsing p program stages) {a t}
    (related : observedRelation p stages a t) :
    Ayxg.LTS.Diverges (sourceSystem p stages) a ↔
      Ayxg.LTS.Diverges (targetSystem p program stages) t :=
  correct.2.2.2.2.2.2.2.2.divergence related

/-- At an actual first exit the matching target must take a visible
    transition and finish, even if no retained value changed. -/
theorem CorrectUsing.match_exit {p : Problem} {program : Program p}
    {stages : List (Constraints (p.source ++ p.target))}
    (correct : CorrectUsing p program stages) {a b t event}
    (related : observedRelation p stages a t)
    (step : (sourceSystem p stages).Tr a event b) (hit : p.exit.Holds b.2.1) :
    (targetSystem p program stages).Tr t (some (true, b.2.2)) (true, b.2.2) := by
  have stop : atExit p b.2.1 = true := hit
  have visible : event = some (true, b.2.2) := by
    obtain ⟨_, _, _, _, _, _, seen⟩ := step
    cases event with
    | none => exact Bool.noConfusion (stop.symm.trans seen.1)
    | some e => exact congrArg some (seen.1.trans (by rw [stop]))
  subst event
  obtain ⟨u, matchStep, _, _, finish⟩ := correct.2.2.2.2.2.2.2.2.forward related step
  obtain ⟨v, w, before, matched, after⟩ := matchStep
  have quiet : ∀ {x y}, Ayxg.LTS.SilentPath (targetSystem p program stages) x y → x = y := by
    intro x y path
    induction path with
    | refl => rfl
    | cons edge _ ih => exact (target_silent edge).trans ih
  rw [stop] at finish
  rw [quiet before]
  rw [(quiet after).trans finish.symm] at matched
  exact matched

theorem CorrectUsing.compatible {p : Problem} {program : Program p}
    {stages : List (Constraints (p.source ++ p.target))}
    (correct : CorrectUsing p program stages) {a t}
    (related : observedRelation p stages a t) (events : List (Bool × Env p.target)) :
    Compatibility.Compatible
      (.ofReading (fun u v => u = a ∧ Ayxg.LTS.Trace (sourceSystem p stages) u events v)
        (fun u x => (atExit p u.2.1, u.2.2) = x))
      (.ofReading (fun u v => u = t ∧ Ayxg.LTS.Trace (targetSystem p program stages) u events v) Eq) :=
  correct.2.2.2.2.2.2.2.2.compatible
    (fun _ _ h x => iff_of_eq (congrArg (fun y => y = x) h.2.2)) related events

/-- Each admitted entry has exactly one intermediate observation, and it is
the valid target fixed by the supplied lossless mapping. -/
theorem CorrectUsing.entry_observation {p : Problem} {program : Program p}
    {stages : List (Constraints (p.source ++ p.target))}
    (correct : CorrectUsing p program stages) {s : SourceState p}
    (entry : p.AtEntry s) :
    ∃! t, IntermediateRelates p stages s t := by
  obtain ⟨t, boundary, _⟩ := p.entry_boundary s entry
  have related := correct.1 s t entry boundary
  refine ⟨t, related, ?_⟩
  intro other otherRelated
  exact correct.2.2.2.2.1 s other t ⟨s, entry, .refl s⟩ otherRelated related

/-- Behavioral correctness and source-chunk origin use exactly the same
compiler-produced intermediate correspondences. -/
def ProgramBuiltUsing (p : Problem) (program : Program p)
    (stages : List (Constraints (p.source ++ p.target))) : Prop :=
  CorrectUsing p program stages ∧ SourceChunkOriginUsing p program stages ∧ p.EntryFeasible

def ProgramBuilt (p : Problem) (program : Program p) : Prop :=
  ∃ stages, ProgramBuiltUsing p program stages

/-- Public successful output: construction discipline and behavioral correctness
are both mandatory. Neither certificate substitutes for the other. -/
structure BuiltProgram (p : Problem) where
  val : Program p
  property : Correct p val
  built : ProgramBuilt p val

/-- Pure semantic existence, retained independently of construction discipline. -/
def SemanticallyRealizable (p : Problem) : Prop := ∃ program, Correct p program

/-- Compiler completeness concerns correct translations obtainable through the
specified construction discipline, not arbitrary observation-factorizations. -/
def Realizable (p : Problem) : Prop :=
  ∃ program, ProgramBuilt p program ∧ Correct p program

theorem Realizable.semantic {p : Problem} (h : Realizable p) : SemanticallyRealizable p := by
  obtain ⟨program, _, correct⟩ := h
  exact ⟨program, correct⟩

/-- A rejection is a mathematical incompatibility of this mapping with the
requested construction discipline and behavior, not an unfinished proof or timeout.
The explanation is for the operator; `impossible` is the checked justification. -/
structure Rejection (p : Problem) where
  explanation : String
  impossible : ¬ Realizable p

/-- An impossible entry cannot produce a correct compilation. -/
def Rejection.infeasibleEntry (p : Problem) (infeasible : ¬ p.EntryFeasible) : Rejection p where
  explanation := "The specified entry has no source state."
  impossible := by
    rintro ⟨_, _, correct⟩
    exact infeasible correct.1

/-- The particular mapping needed to translate an edge. -/
inductive MappingRequest (p : Problem) where
  | guard (edge : SymbolicTransition Unit p.source) (input : Construction.MissingInput p.source)
  | output (edge : SymbolicTransition Unit p.source) (slot : Slot p.target)
  | update (edge : SymbolicTransition Unit p.source) (slot : Slot p.target)
      (input : Construction.MissingInput p.source)

/-- One completed output expression from an otherwise unfinished edge. -/
structure RetainedOutput (p : Problem) (condition : Expr p.source .bool) (source : SymbolicLabel p.source) where
  sort : TermSort
  slot : Var p.target sort
  value : Expr p.target sort
  agrees : ∀ sourceBefore targetBefore targetAfter,
    PathRelates p condition sourceBefore targetBefore →
    p.mapping.val.Relates (source.update.eval sourceBefore) targetAfter →
    Eval.eval targetBefore value = Env.lookup targetAfter slot

/-- Work already completed on the edge that needs a mapping. -/
structure PartialEdge (p : Problem) where
  source : SymbolicLabel p.source
  condition : Expr p.source .bool
  guard : Option (Construction.CheckedExpr (PathRelates p condition) source.guard)
  outputs : List (RetainedOutput p condition source)

structure PendingMapping (p : Problem) where
  request : MappingRequest p
  progress : PartialEdge p

abbrev IndexedCandidate (p : Problem) :=
  { edge : IndexedEdge p.source p.controlCtx p.controlView // edge ∈ p.indexedEdges } × Nat

/-- Pending compiler work, including the preceding source substitutions. -/
structure WorkItem (p : Problem) where
  candidate : IndexedCandidate p
  prior : SymbolicLabel p.source

/-- Prepared once: known literal source sites are indexed. Other edges stay in remaining. -/
abbrev SuccessorIndex (p : Problem) := ControlIndex.Table (IndexedCandidate p)

def SuccessorIndex.hasSymbolic {p : Problem} (t : SuccessorIndex p) :=
  t.contains none

/-- Preserve a continuation without resolving its symbolic control expression. -/
structure DeferredSuccessor (p : Problem) where
  prior : SymbolicLabel p.source

def DeferredSuccessor.site {p : Problem} (deferred : DeferredSuccessor p) :
    SymbolicView p.source p.controlCtx :=
  fun v => (p.controlView v).subst deferred.prior.update.toSubst

/-- A FIFO work queue with amortized constant-time enqueuing. -/
structure WorkQueue (α : Type) where
  front : List α
  back : List α

def WorkQueue.empty : WorkQueue α := ⟨[], []⟩
def WorkQueue.enqueueAll (queue : WorkQueue α) (items : List α) : WorkQueue α :=
  ⟨queue.front, items.reverse ++ queue.back⟩
def WorkQueue.toList (queue : WorkQueue α) : List α := queue.front ++ queue.back.reverse
def WorkQueue.length (queue : WorkQueue α) : Nat := queue.front.length + queue.back.length

omit [FPInterpretation] in
/-- Enqueuing preserves FIFO order. -/
theorem WorkQueue.toList_enqueueAll (queue : WorkQueue α) (items : List α) :
    (queue.enqueueAll items).toList = queue.toList ++ items := by
  simp [WorkQueue.toList, WorkQueue.enqueueAll, List.reverse_append, List.append_assoc]

structure Worklist (p : Problem) where
  ready : WorkQueue (WorkItem p)
  remaining : Std.TreeMap Nat (IndexedCandidate p) compare
  pendingComparison : WorkQueue (WorkItem p)
  deferred : WorkQueue (DeferredSuccessor p)
  successors : SuccessorIndex p

structure Frontier (p : Problem) where
  work : Worklist p
  translated : List (RetainedAlternative p)
  requests : List (PendingMapping p)
  unfinished : List (SymbolicTransition Unit p.source)
  stalled : List (WorkItem p)

inductive Result (p : Problem) where
  | compiled (program : BuiltProgram p)
  | rejected (diagnostic : Rejection p)
  | mappingRequest (requests : List (PendingMapping p)) (retained : List (RetainedAlternative p))
      (unfinished : List (SymbolicTransition Unit p.source)) (work : Worklist p) (stalled : List (WorkItem p))

/-- Obligation for a terminating deterministic compiler, not its implementation.
A successful return contains the entire AYXG system. Rejections require proof
of incompatibility; missing mappings are requested explicitly.
This is a specification type; no compiler inhabitant has been constructed.
Lean also permits noncomputable inhabitants: executable code must be validated
when implemented, with an executable version of the SAME FP interpretation.
This contract specifies exactness/completeness, not a runtime bound. -/
structure VerifiedCompiler where
  run : (p : Problem) → Result p
  sound : ∀ p program, run p = .compiled program → Correct p program.val
  constructed : ∀ p program, run p = .compiled program → ProgramBuilt p program.val
  complete : ∀ p, Realizable p →
    (∃ program, run p = .compiled program) ∨
      (∃ requests retained unfinished work stalled, run p = .mappingRequest requests retained unfinished work stalled)

/-- No conforming compiler may reject a problem having a correct constructible output. -/
theorem cannot_reject (compiler : VerifiedCompiler) (p : Problem)
    (possible : Realizable p) (diagnostic : Rejection p) :
    compiler.run p ≠ .rejected diagnostic := by
  exact False.elim (diagnostic.impossible possible)

/-- A realizable problem cannot be rejected; it succeeds or requests a mapping. -/
theorem success_or_request_of_realizable (run : (p : Problem) → Result p)
    (p : Problem) (possible : Realizable p) :
    (∃ program, run p = .compiled program) ∨
      (∃ requests retained unfinished work stalled, run p = .mappingRequest requests retained unfinished work stalled) := by
  cases h : run p with
  | compiled program => exact Or.inl ⟨program, rfl⟩
  | rejected diagnostic => exact False.elim (diagnostic.impossible possible)
  | mappingRequest requests retained unfinished work stalled =>
      exact Or.inr ⟨requests, retained, unfinished, work, stalled, rfl⟩

end Fsoa.Compiler
