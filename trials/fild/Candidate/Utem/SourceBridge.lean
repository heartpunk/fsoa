import FildUtem

namespace Fsoa.Fild.Utem
open Ayxg.QfAbv Ayxg.LTS.QfAbv Futamura.Reference
set_option maxRecDepth 100000
set_option maxHeartbeats 0
variable [FPInterpretation]

def EdgeCoherent (edge : SourceData.Edge) : Prop :=
  edge.pc < 2^64 ∧ edge.nextPC = edge.label.update.toSubst (slot[17])

def EdgesCoherent : List SourceData.Edge → Prop
  | [] => True
  | edge :: rest => EdgeCoherent edge ∧ EdgesCoherent rest

theorem EdgesCoherent.member {edges : List SourceData.Edge}
    (h : EdgesCoherent edges) {edge} (member : edge ∈ edges) : EdgeCoherent edge := by
  induction edges with
  | nil => simp at member
  | cons head rest ih =>
    rcases List.mem_cons.mp member with rfl | member
    · exact h.1
    · exact ih h.2 member

theorem EdgesCoherent.append {left right : List SourceData.Edge}
    (hl : EdgesCoherent left) (hr : EdgesCoherent right) : EdgesCoherent (left ++ right) := by
  induction left with
  | nil => exact hr
  | cons edge rest ih => exact ⟨hl.1, ih hl.2⟩

private theorem coherent_Source000000000039cae0 : EdgesCoherent SourceData.Source000000000039cae0.edges := by
  simp only [SourceData.Source000000000039cae0.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000003a6340 : EdgesCoherent SourceData.Source00000000003a6340.edges := by
  simp only [SourceData.Source00000000003a6340.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000003a8ee0 : EdgesCoherent SourceData.Source00000000003a8ee0.edges := by
  simp only [SourceData.Source00000000003a8ee0.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000003afd30 : EdgesCoherent SourceData.Source00000000003afd30.edges := by
  simp only [SourceData.Source00000000003afd30.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000003c0600 : EdgesCoherent SourceData.Source00000000003c0600.edges := by
  simp only [SourceData.Source00000000003c0600.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000003c0690 : EdgesCoherent SourceData.Source00000000003c0690.edges := by
  simp only [SourceData.Source00000000003c0690.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source0000000000838810 : EdgesCoherent SourceData.Source0000000000838810.edges := by
  simp only [SourceData.Source0000000000838810.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

private theorem coherent_Source00000000008388c0 : EdgesCoherent SourceData.Source00000000008388c0.edges := by
  simp only [SourceData.Source00000000008388c0.edges, EdgesCoherent, EdgeCoherent]
  repeat' apply And.intro
  all_goals first | rfl | decide

theorem source_edges_coherent : EdgesCoherent SourceData.edges := by
  unfold SourceData.edges
  refine coherent_Source000000000039cae0.append ?_
  refine coherent_Source00000000003a6340.append ?_
  refine coherent_Source00000000003a8ee0.append ?_
  refine coherent_Source00000000003afd30.append ?_
  refine coherent_Source00000000003c0600.append ?_
  refine coherent_Source00000000003c0690.append ?_
  refine coherent_Source0000000000838810.append ?_
  exact coherent_Source00000000008388c0

/-- Reconstruct the redundant Nat control from the existing symbolic RIP. -/
def restore (env : Env SourceData.Host) : Config Nat SourceData.Host :=
  ⟨(Env.lookup env (slot[17])).toNat, env⟩

theorem restore_entry (operand : Input) (memory : Mem 64 8) :
    restore (entry.eval (.cons operand (.cons memory .nil))) =
      sourceEntryWithMemory operand memory := by rfl

/-- Every original source successor has coherent redundant control, so the
bridge is closed under all original source steps, not only selected successors. -/
theorem source_successor_coherent (before after : Config Nat SourceData.Host)
    (edge : SourceData.Edge) (step : SourceData.source.toLTS.Tr before edge after) :
    after = restore after.env := by
  rcases step with ⟨member, _, _, next⟩
  have hc := source_edges_coherent.member (List.mem_filter.mp member).1
  rw [← next]
  change Config.mk (Eval.evalBv before.env edge.nextPC).toNat
    (edge.label.update.eval before.env) = restore (edge.label.update.eval before.env)
  unfold restore
  rw [StateUpdate.lookup_eval_eq_eval_toSubst, hc.2]
  rfl

/-- The Unit-control model is exactly the original model on coherent states. -/
theorem source_step_exact (before after : Env SourceData.Host) (edge : SourceData.Edge) :
    SourceData.source.toLTS.Tr (restore before) edge (restore after) ↔
      system.toLTS.Tr ⟨(), before⟩ edge ⟨(), after⟩ := by
  rw [source_step_iff]
  simp only [system]
  constructor
  · rintro ⟨member, sourceControl, enabled, next⟩
    have hm : edge ∈ SourceData.edges := (List.mem_filter.mp member).1
    have hc := source_edges_coherent.member hm
    have hu : edge.label.update.eval before = after := congrArg Config.env next
    refine ⟨hm, ?_, hu⟩
    simp only [label, Eval.eval, Bool.and_eq_true, beq_iff_eq]
    refine ⟨?_, enabled⟩
    apply BitVec.eq_of_toNat_eq
    change (Env.lookup before (slot[17])).toNat = edge.pc % 2^64
    rw [Nat.mod_eq_of_lt hc.1]
    exact sourceControl.symm
  · rintro ⟨member, enabled, updated⟩
    change edge.label.update.eval before = after at updated
    have hc := source_edges_coherent.member member
    have guard : Env.lookup before (slot[17]) = BitVec.ofNat 64 edge.pc ∧
        Eval.evalBool before edge.label.guard = true := by
      simpa [label, Eval.eval, Eval.evalBool] using enabled
    have pc : edge.pc = (restore before).control := by
      change edge.pc = (Env.lookup before (slot[17])).toNat
      rw [guard.1]
      exact (Nat.mod_eq_of_lt hc.1).symm
    refine ⟨List.mem_filter.mpr ⟨member, by simpa using pc⟩, pc, guard.2, ?_⟩
    have hnext : Eval.eval before edge.nextPC = Env.lookup after (slot[17]) := by
      rw [hc.2, ← StateUpdate.lookup_eval_eq_eval_toSubst, updated]
    change Config.mk _ _ = Config.mk _ _
    apply congrArg₂ Config.mk
    · exact congrArg BitVec.toNat hnext
    · exact updated

end Fsoa.Fild.Utem
