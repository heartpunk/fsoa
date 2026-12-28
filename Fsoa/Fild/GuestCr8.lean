module

public import Fsoa.Slot
public import Fsoa.Mapping
public import Std.Tactic.BVDecide

@[expose] public section

namespace Fsoa.Fild.GuestCr8
open Ayxg.QfAbv

private theorem lookup_head {d : Decl} {Γ : Ctx}
    (value : Denote d.sort) (rest : Env Γ) :
    Env.lookup (.cons value rest) .here = value := rfl

/-- QEMU TCG representations used by helper_read_cr8. vapic_tpr is the byte
read from the bound guest RAM when vapic_paddr is nonzero; it is not an
independent target slot. The concrete binding must supply that same byte. -/
abbrev Source : Ctx :=
  [⟨"hflags2", .bv 32⟩, ⟨"int_ctl", .bv 32⟩,
   ⟨"apic_present", .bool⟩, ⟨"vapic_enabled", .bool⟩,
   ⟨"apic_tpr", .bv 8⟩, ⟨"vapic_tpr", .bv 8⟩]

abbrev Target : Ctx := [⟨"cr8", .bv 64⟩]

/-- helper_read_cr8: HF2_VINTR_MASK=8 selects int_ctl & 15.
Otherwise cpu_get_apic_tpr returns zero for a missing APIC, or the high
nibble of TPR after synchronization from virtual-APIC memory when enabled. -/
def decoded {tail : Ctx} : Expr (Source ++ tail) (.bv 64) :=
  .ite (.eqBv 32 (.bvBin .and 32 (.var .here) (.bvLit 32 8)) (.bvLit 32 0))
    (.ite (.var (slot[2]))
      (.zeroExt 4 60 (.extract ⟨7, 4, by decide, by decide⟩
        (.ite (.var (slot[3]))
          (.var (slot[5]))
          (.var (slot[4])))))
      (.bvLit 64 0))
    (.zeroExt 4 60 (.extract ⟨3, 0, by decide, by decide⟩
      (.var (slot[1]))))

def correspondence : Expr (Source ++ Target) .bool :=
  .eqBv 64 decoded
    (.var (slot[6]))

def targetValid : Expr Target .bool :=
  .bvUlt 64 (.var .here) (.bvLit 64 16)

variable [FPInterpretation]
def project (source : Env Source) : Env Target :=
  .cons (Eval.eval source (decoded (tail := []))) .nil

theorem correspondence_iff (source : Env Source) (target : Env Target) :
    Eval.evalBool (pairEnv source target) correspondence = true ↔
      project source = target := by
  match source with
  | env![flags, ctl, present, enabled, tpr, vapic] =>
    cases target with | cons cr8 target =>
    cases target
    simp [correspondence, project, decoded, pairEnv, Eval.evalBool, Eval.eval, Env.lookup]

theorem project_valid (source : Env Source) :
    Eval.evalBool (project source) targetValid = true := by
  match source with
  | env![flags, ctl, present, enabled, tpr, vapic] =>
    simp only [project, targetValid, decoded, Eval.evalBool, Eval.eval,
      Source, Target, Env.lookup, lookup_head, Eval.BvBinOp.apply]
    dsimp [Env.lookup]
    have hc := (ctl.extractLsb' 0 4).isLt
    have ht := (tpr.extractLsb' 4 4).isLt
    have hv := (vapic.extractLsb' 4 4).isLt
    cases (flags &&& 8) == 0 <;> cases present <;> cases enabled <;>
      simp [BitVec.ult] <;> omega

end Fsoa.Fild.GuestCr8
