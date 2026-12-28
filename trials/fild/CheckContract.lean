import Fsoa.Fild.GuestRepresentative.Preparation

-- The fixed contract check must include coverage, not just its proposition.
#check Fsoa.Fild.GuestRepresentative.coverage
#check Fsoa.Fild.GuestRepresentative.entry_bijection

-- Inspect the transitive proof dependencies as part of contract review.
#print axioms Fsoa.Fild.GuestRepresentative.coverage
#print axioms Fsoa.Fild.GuestRepresentative.entry_bijection
