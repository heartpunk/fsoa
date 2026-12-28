import Fsoa.TransitionMapping
import Fsoa.Fild.GuestPreparation
import Fsoa.Fild.Source

namespace Fsoa.Fild
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]

/-- The operand selects a system; it is not mutable target state. -/
abbrev TargetProgram := GuestPreparation.RAM → Input →
  List (SymbolicLabel GuestState.Target)

def targetStep (program : TargetProgram) (ram : GuestPreparation.RAM) (input : Input)
    (before after : Env GuestState.Target) : Prop :=
  ∃ label ∈ program ram input, label.denotes before after

def sourceStep (before after : Config Nat SourceData.Host) : Prop :=
  ∃ edge, SourceData.source.toLTS.Tr before edge after

/-- Observation is the full fixed guest-state relation, including backed RAM. -/
def observeSource (ram : GuestPreparation.RAM)
    (state : Config Nat SourceData.Host) : Env GuestState.Target :=
  GuestState.observe ram state

/-- One candidate system per fixed RAM binding and operand, not per initial
source representative. Every prepared representative is related at entry.
The relation must preserve the meaning of the full guest state throughout the
weak bisimulation; host implementation state exists only on the source side. -/
def CorrectProjection (program : TargetProgram) : Prop :=
  ∀ ram input, ∃ R : Config Nat SourceData.Host → Env GuestState.Target → Prop,
    (∀ memory, GuestPreparation.Prepared ram memory →
      R (sourceEntryWithMemory input memory)
        (observeSource ram (sourceEntryWithMemory input memory))) ∧
    WeakBisimulation sourceStep (targetStep program ram input) (observeSource ram) R ∧
    (∀ source target, R source target → GuestState.ObservationWellFormed ram source)

structure Submission where
  program : TargetProgram
  correct : CorrectProjection program

end Fsoa.Fild
