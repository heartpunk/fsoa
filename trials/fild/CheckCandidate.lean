import Candidate

open Ayxg.QfAbv

-- Check the named deliverable, not merely that the candidate file compiles.
example [FPInterpretation] : Nonempty Fsoa.Fild.Submission :=
  ⟨Fsoa.Fild.Candidate.submission⟩

-- Review this transitive dependency report: no sorryAx or candidate-added axiom.
#print axioms Fsoa.Fild.Candidate.submission
