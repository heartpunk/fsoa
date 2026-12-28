module

public import Fsoa.Mapping
public import Fsoa.Slot
public import Std.Tactic.BVDecide

@[expose] public section

/- QEMU 11.1.2: target/i386/tcg/fpu_helper.c helper_fild{l,ll}_ST0,
update_fp_status, cpu_init_fp_statuses; include/fpu/softfloat-types.h.
This is the x87 state slice at helper entry/exit, not a memory reader.
floatx80 is represented by its exact low/high bit fields, preserving NaNs.
QEMU empty tags are bytes 0 (occupied) or 1 (empty), not full x87 tag words.
The target explicitly uses that same empty-bit representation.
-/
namespace Fsoa.Fild
open Ayxg.QfAbv
variable [FPInterpretation]

omit [FPInterpretation] in
@[simp] private theorem lookup_here {d : Decl} {Γ : Ctx}
    (v : Denote d.sort) (rest : Env Γ) : Env.lookup (.cons v rest) .here = v := rfl

omit [FPInterpretation] in
@[simp] private theorem lookup_there {d : Decl} {Γ : Ctx}
    (v : Denote d.sort) (rest : Env Γ) (x : Var Γ sort) :
    Env.lookup (.cons v rest) (.there x) = Env.lookup rest x := rfl

abbrev Qemu : Ctx :=
  [⟨"fpregs[0].low", .bv 64⟩,
   ⟨"fpregs[1].low", .bv 64⟩,
   ⟨"fpregs[2].low", .bv 64⟩,
   ⟨"fpregs[3].low", .bv 64⟩,
   ⟨"fpregs[4].low", .bv 64⟩,
   ⟨"fpregs[5].low", .bv 64⟩,
   ⟨"fpregs[6].low", .bv 64⟩,
   ⟨"fpregs[7].low", .bv 64⟩,
   ⟨"fpregs[0].high", .bv 16⟩,
   ⟨"fpregs[1].high", .bv 16⟩,
   ⟨"fpregs[2].high", .bv 16⟩,
   ⟨"fpregs[3].high", .bv 16⟩,
   ⟨"fpregs[4].high", .bv 16⟩,
   ⟨"fpregs[5].high", .bv 16⟩,
   ⟨"fpregs[6].high", .bv 16⟩,
   ⟨"fpregs[7].high", .bv 16⟩,
   ⟨"fpstt", .bv 32⟩,
   ⟨"fptags", .bv 64⟩,
   ⟨"fpus", .bv 16⟩,
   ⟨"fpuc", .bv 16⟩,
   ⟨"fpop", .bv 16⟩,
   ⟨"fpcs", .bv 16⟩,
   ⟨"fpds", .bv 16⟩,
   ⟨"fpip", .bv 64⟩,
   ⟨"fpdp", .bv 64⟩,
   ⟨"fp_status", .bv 64⟩,
   ⟨"ft0.low", .bv 64⟩,
   ⟨"ft0.high", .bv 16⟩]

abbrev X87 : Ctx :=
  [⟨"x87_physical_0", .bv 80⟩,
   ⟨"x87_physical_1", .bv 80⟩,
   ⟨"x87_physical_2", .bv 80⟩,
   ⟨"x87_physical_3", .bv 80⟩,
   ⟨"x87_physical_4", .bv 80⟩,
   ⟨"x87_physical_5", .bv 80⟩,
   ⟨"x87_physical_6", .bv 80⟩,
   ⟨"x87_physical_7", .bv 80⟩,
   ⟨"x87_top", .bv 32⟩,
   ⟨"x87_empty_bytes", .bv 64⟩,
   ⟨"x87_status_without_top", .bv 16⟩,
   ⟨"x87_control", .bv 16⟩,
   ⟨"x87_opcode", .bv 16⟩,
   ⟨"x87_code_segment", .bv 16⟩,
   ⟨"x87_data_segment", .bv 16⟩,
   ⟨"x87_instruction_pointer", .bv 64⟩,
   ⟨"x87_data_pointer", .bv 64⟩]

def project (s : Env Qemu) : Env X87 :=
  env![(Env.lookup s (slot[8])) ++ (Env.lookup s (slot[0])),
      (Env.lookup s (slot[9])) ++ (Env.lookup s (slot[1])),
      (Env.lookup s (slot[10])) ++ (Env.lookup s (slot[2])),
      (Env.lookup s (slot[11])) ++ (Env.lookup s (slot[3])),
      (Env.lookup s (slot[12])) ++ (Env.lookup s (slot[4])),
      (Env.lookup s (slot[13])) ++ (Env.lookup s (slot[5])),
      (Env.lookup s (slot[14])) ++ (Env.lookup s (slot[6])),
      (Env.lookup s (slot[15])) ++ (Env.lookup s (slot[7])),
      (Env.lookup s (slot[16])),
      (Env.lookup s (slot[17])),
      (Env.lookup s (slot[18])),
      (Env.lookup s (slot[19])),
      (Env.lookup s (slot[20])),
      (Env.lookup s (slot[21])),
      (Env.lookup s (slot[22])),
      (Env.lookup s (slot[23])),
      (Env.lookup s (slot[24]))]

namespace MappingDetail

def all (xs : List (Expr Γ .bool)) : Expr Γ .bool :=
  xs.foldr .boolAnd (.boolLit true)

def slice (hi lo : Nat) (h : hi < w) (hl : lo ≤ hi)
    (x : Expr Γ (.bv w)) : Expr Γ (.bv (hi - lo + 1)) :=
  .extract ⟨hi, lo, h, hl⟩ x

/-- QEMU enum encodings: RC 0,1,2,3 unchanged; PC 00→2, 10→1,
01/11→0 (single/double/extended). The reserved PC encoding follows QEMU. -/
def softConfig (cw : Expr Γ (.bv 16)) : Expr Γ (.bv 64) :=
  let rc := .zeroExt 2 62 (slice 11 10 (by decide) (by decide) cw)
  let pc := slice 9 8 (by decide) (by decide) cw
  let prec := Expr.ite (.eqBv 2 pc (.bvLit 2 0)) (.bvLit 64 2)
    (.ite (.eqBv 2 pc (.bvLit 2 2)) (.bvLit 64 1) (.bvLit 64 0))
  .bvBin .or 64 (.bvLit 64 0xc000000500000000)
    (.bvBin .or 64 (.bvBin .shl 64 rc (.bvLit 64 16))
      (.bvBin .shl 64 prec (.bvLit 64 19)))

end MappingDetail
open MappingDetail

/-- Valid x87 slice: stack index and empty bytes have their concrete QEMU
ranges; TOP resides in fpstt, not in the stored fpus bits. All payload bits,
control-word encodings, pointers, opcode, and other status bits are retained. -/
def targetValid : Expr X87 .bool := all
  [.bvUlt 32 (.var (slot[8])) (.bvLit 32 8),
   .bvUle 8 (slice 7 0 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 15 8 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 23 16 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 31 24 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 39 32 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 47 40 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 55 48 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .bvUle 8 (slice 63 56 (by decide) (by decide) (.var (slot[9]))) (.bvLit 8 1),
   .eqBv 16 (.bvBin .and 16 (.var (slot[10])) (.bvLit 16 0x3800)) (.bvLit 16 0)]

/-- Fixed x86 SoftFloat settings and control-word-derived caches. Padding and the low
16 accumulated SoftFloat exception bits are explicitly quotiented away: they
are not fpus. FILD integer conversion is exact; unlike other helpers, it does
not merge those accumulated flags into fpus. FT0 is helper scratch, not ST(0).
This state relation does NOT assert transition compatibility for other helpers. -/
def sourceValid : Expr Qemu .bool := all
  [.bvUlt 32 (.var (slot[16])) (.bvLit 32 8),
   .bvUle 8 (slice 7 0 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 15 8 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 23 16 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 31 24 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 39 32 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 47 40 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 55 48 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .bvUle 8 (slice 63 56 (by decide) (by decide) (.var (slot[17]))) (.bvLit 8 1),
   .eqBv 16 (.bvBin .and 16 (.var (slot[18])) (.bvLit 16 0x3800)) (.bvLit 16 0),
   .eqBv 64 (.bvBin .and 64 (.var (slot[25])) (.bvLit 64 0xffff7f077fff0000)) (softConfig (.var (slot[19])))]

abbrev spaces : StateSpaces :=
  ⟨Qemu, X87, Constraints.singleton sourceValid, Constraints.singleton targetValid⟩

def correspondence : Expr (Qemu ++ X87) .bool := all
  [.eqBv 80 (.concat 16 64 (.var (slot[8])) (.var (slot[0]))) (.var (slot[28])),
   .eqBv 80 (.concat 16 64 (.var (slot[9])) (.var (slot[1]))) (.var (slot[29])),
   .eqBv 80 (.concat 16 64 (.var (slot[10])) (.var (slot[2]))) (.var (slot[30])),
   .eqBv 80 (.concat 16 64 (.var (slot[11])) (.var (slot[3]))) (.var (slot[31])),
   .eqBv 80 (.concat 16 64 (.var (slot[12])) (.var (slot[4]))) (.var (slot[32])),
   .eqBv 80 (.concat 16 64 (.var (slot[13])) (.var (slot[5]))) (.var (slot[33])),
   .eqBv 80 (.concat 16 64 (.var (slot[14])) (.var (slot[6]))) (.var (slot[34])),
   .eqBv 80 (.concat 16 64 (.var (slot[15])) (.var (slot[7]))) (.var (slot[35])),
   .eqBv 32 (.var (slot[16])) (.var (slot[36])),
   .eqBv 64 (.var (slot[17])) (.var (slot[37])),
   .eqBv 16 (.var (slot[18])) (.var (slot[38])),
   .eqBv 16 (.var (slot[19])) (.var (slot[39])),
   .eqBv 16 (.var (slot[20])) (.var (slot[40])),
   .eqBv 16 (.var (slot[21])) (.var (slot[41])),
   .eqBv 16 (.var (slot[22])) (.var (slot[42])),
   .eqBv 64 (.var (slot[23])) (.var (slot[43])),
   .eqBv 64 (.var (slot[24])) (.var (slot[44]))]

def sourceEquivalent : Expr (Qemu ++ Qemu) .bool := all
  [.eqBv 80 (.concat 16 64 (.var (slot[8])) (.var (slot[0]))) (.concat 16 64 (.var (slot[36])) (.var (slot[28]))),
   .eqBv 80 (.concat 16 64 (.var (slot[9])) (.var (slot[1]))) (.concat 16 64 (.var (slot[37])) (.var (slot[29]))),
   .eqBv 80 (.concat 16 64 (.var (slot[10])) (.var (slot[2]))) (.concat 16 64 (.var (slot[38])) (.var (slot[30]))),
   .eqBv 80 (.concat 16 64 (.var (slot[11])) (.var (slot[3]))) (.concat 16 64 (.var (slot[39])) (.var (slot[31]))),
   .eqBv 80 (.concat 16 64 (.var (slot[12])) (.var (slot[4]))) (.concat 16 64 (.var (slot[40])) (.var (slot[32]))),
   .eqBv 80 (.concat 16 64 (.var (slot[13])) (.var (slot[5]))) (.concat 16 64 (.var (slot[41])) (.var (slot[33]))),
   .eqBv 80 (.concat 16 64 (.var (slot[14])) (.var (slot[6]))) (.concat 16 64 (.var (slot[42])) (.var (slot[34]))),
   .eqBv 80 (.concat 16 64 (.var (slot[15])) (.var (slot[7]))) (.concat 16 64 (.var (slot[43])) (.var (slot[35]))),
   .eqBv 32 (.var (slot[16])) (.var (slot[44])),
   .eqBv 64 (.var (slot[17])) (.var (slot[45])),
   .eqBv 16 (.var (slot[18])) (.var (slot[46])),
   .eqBv 16 (.var (slot[19])) (.var (slot[47])),
   .eqBv 16 (.var (slot[20])) (.var (slot[48])),
   .eqBv 16 (.var (slot[21])) (.var (slot[49])),
   .eqBv 16 (.var (slot[22])) (.var (slot[50])),
   .eqBv 64 (.var (slot[23])) (.var (slot[51])),
   .eqBv 64 (.var (slot[24])) (.var (slot[52]))]

/-- The complete x87 slice correspondence. Erased scratch/cache slots are
accounted for by the source quotient rather than artificial ownership. -/
abbrev mapping : StateMapping spaces where
  constraint := Constraints.singleton correspondence


theorem correspondence_iff (s : Env Qemu) (t : Env X87) :
    Eval.evalBool (pairEnv s t) correspondence = true ↔ project s = t := by
  match s, t with
  | env![s0, s1, s2, s3, s4, s5, s6, s7, s8, s9,
      s10, s11, s12, s13, s14, s15, s16, s17, s18, s19,
      s20, s21, s22, s23, s24, s25, s26, s27],
    env![t0, t1, t2, t3, t4, t5, t6, t7, t8, t9,
      t10, t11, t12, t13, t14, t15, t16] =>
    simp [correspondence, all, Eval.evalBool, Eval.eval, pairEnv, project, Qemu, X87]

theorem equivalent_iff (s : Env Qemu) (t : Env Qemu) :
    Eval.evalBool (pairEnv s t) sourceEquivalent = true ↔ project s = project t := by
  match s, t with
  | env![s0, s1, s2, s3, s4, s5, s6, s7, s8, s9,
      s10, s11, s12, s13, s14, s15, s16, s17, s18, s19,
      s20, s21, s22, s23, s24, s25, s26, s27],
    env![t0, t1, t2, t3, t4, t5, t6, t7, t8, t9,
      t10, t11, t12, t13, t14, t15, t16, t17, t18, t19,
      t20, t21, t22, t23, t24, t25, t26, t27] =>
    simp [sourceEquivalent, all, Eval.evalBool, Eval.eval, pairEnv, project, Qemu, X87]

def quotient : SourceQuotient spaces where
  equivalent := Constraints.singleton sourceEquivalent
  equivalence := {
    refl := fun a => (Constraints.holds_singleton _ _).mpr ((equivalent_iff a.val a.val).mpr rfl)
    symm := fun h => (Constraints.holds_singleton _ _).mpr
      ((equivalent_iff _ _).mpr ((equivalent_iff _ _).mp ((Constraints.holds_singleton _ _).mp h)).symm)
    trans := fun h k => (Constraints.holds_singleton _ _).mpr
      ((equivalent_iff _ _).mpr
        (((equivalent_iff _ _).mp ((Constraints.holds_singleton _ _).mp h)).trans
          ((equivalent_iff _ _).mp ((Constraints.holds_singleton _ _).mp k)))) }


/-- A representative, not an installer: split each 80-bit payload, reconstruct
control-derived SoftFloat configuration, choose zero scratch flags and FT0. -/
def representative (t : Env X87) : Env Qemu :=
  env![(Env.lookup t (slot[0])).extractLsb' 0 64,
      (Env.lookup t (slot[1])).extractLsb' 0 64,
      (Env.lookup t (slot[2])).extractLsb' 0 64,
      (Env.lookup t (slot[3])).extractLsb' 0 64,
      (Env.lookup t (slot[4])).extractLsb' 0 64,
      (Env.lookup t (slot[5])).extractLsb' 0 64,
      (Env.lookup t (slot[6])).extractLsb' 0 64,
      (Env.lookup t (slot[7])).extractLsb' 0 64,
      (Env.lookup t (slot[0])).extractLsb' 64 16,
      (Env.lookup t (slot[1])).extractLsb' 64 16,
      (Env.lookup t (slot[2])).extractLsb' 64 16,
      (Env.lookup t (slot[3])).extractLsb' 64 16,
      (Env.lookup t (slot[4])).extractLsb' 64 16,
      (Env.lookup t (slot[5])).extractLsb' 64 16,
      (Env.lookup t (slot[6])).extractLsb' 64 16,
      (Env.lookup t (slot[7])).extractLsb' 64 16,
      (Env.lookup t (slot[8])),
      (Env.lookup t (slot[9])),
      (Env.lookup t (slot[10])),
      (Env.lookup t (slot[11])),
      (Env.lookup t (slot[12])),
      (Env.lookup t (slot[13])),
      (Env.lookup t (slot[14])),
      (Env.lookup t (slot[15])),
      (Env.lookup t (slot[16])),
      Eval.eval t (softConfig (.var (slot[11]))),
      0,
      0]

omit [FPInterpretation] in
private theorem repack (x : BitVec 80) :
    x.extractLsb' 64 16 ++ x.extractLsb' 0 64 = x :=
  BitVec.extractLsb'_append_extractLsb' (w := 16) (len := 64)

theorem project_representative (t : Env X87) : project (representative t) = t := by
  match t with
  | env![t0, t1, t2, t3, t4, t5, t6, t7, t8, t9,
      t10, t11, t12, t13, t14, t15, t16] =>
    simp [project, representative, Qemu, X87,
      repack]

theorem project_valid (s : Env Qemu)
    (h : Eval.evalBool s sourceValid = true) :
    Eval.evalBool (project s) targetValid = true := by
  match s with
  | env![s0, s1, s2, s3, s4, s5, s6, s7, s8, s9,
      s10, s11, s12, s13, s14, s15, s16, s17, s18, s19,
      s20, s21, s22, s23, s24, s25, s26, s27] =>
    simp [sourceValid, targetValid, all, project, Eval.eval,
      Qemu, X87] at h ⊢
    exact ⟨h.1, h.2.1, h.2.2.1, h.2.2.2.1, h.2.2.2.2.1,
      h.2.2.2.2.2.1, h.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.1,
      h.2.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.1⟩

omit [FPInterpretation] in
private theorem config_mask (cw : BitVec 16) :
    let rc := (cw.extractLsb 11 10).zeroExtend 64
    let pc := cw.extractLsb 9 8
    let prec : BitVec 64 := if pc == 0 then 2 else if pc == 2 then 1 else 0
    let config : BitVec 64 := 0xc000000500000000 ||| (rc <<< 16 ||| prec <<< 19)
    config &&& 0xffff7f077fff0000 = config := by
  bv_decide

theorem representative_valid (t : Env X87)
    (h : Eval.evalBool t targetValid = true) :
    Eval.evalBool (representative t) sourceValid = true := by
  match t with
  | env![t0, t1, t2, t3, t4, t5, t6, t7, t8, t9,
      t10, t11, t12, t13, t14, t15, t16] =>
    simp [sourceValid, targetValid, all, representative, Eval.eval,
      Qemu, X87] at h ⊢
    refine ⟨h.1, h.2.1, h.2.2.1, h.2.2.2.1, h.2.2.2.2.1,
      h.2.2.2.2.2.1, h.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.1,
      h.2.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2, ?_⟩
    simpa [softConfig, slice, Eval.eval, Eval.BvBinOp.apply, Env.lookup] using config_mask t11

omit [FPInterpretation] in
private theorem env_ext {Γ : Ctx} (a b : Env Γ)
    (h : ∀ s (v : Var Γ s), Env.lookup a v = Env.lookup b v) : a = b := by
  induction Γ with
  | nil => cases a; cases b; rfl
  | cons d Γ ih =>
    cases a with
    | cons av ar =>
      cases b with
      | cons bv br =>
        have hv := h _ .here
        have hr := ih ar br (fun s v => h s (.there v))
        cases hv; cases hr; rfl

private theorem mapping_relates (s : Env Qemu) (t : Env X87) :
    mapping.Relates s t ↔ project s = t := by
  constructor
  · intro h; exact (correspondence_iff s t).mp ((Constraints.holds_singleton _ _).mp h)
  · intro h; exact (Constraints.holds_singleton _ _).mpr ((correspondence_iff s t).mpr h)

def lossless : LosslessStateMapping spaces quotient :=
  ⟨mapping, by
    constructor
    · intro s s' t _ _ _ he
      have hp := (equivalent_iff s s').mp ((Constraints.holds_singleton _ _).mp he)
      exact (mapping_relates s t).trans ((congrArg (fun x => x = t) hp).to_iff.trans (mapping_relates s' t).symm)
    · constructor
      · intro s hs
        exact ⟨project s, (Constraints.holds_singleton _ _).mpr
            (project_valid s ((Constraints.holds_singleton _ _).mp hs)), (mapping_relates _ _).mpr rfl,
          fun t _ ht => ((mapping_relates _ _).mp ht).symm⟩
      · intro t ht
        refine ⟨representative t, (Constraints.holds_singleton _ _).mpr
          (representative_valid t ((Constraints.holds_singleton _ _).mp ht)),
          (mapping_relates _ _).mpr (project_representative t), ?_⟩
        intro s _ hs
        exact (Constraints.holds_singleton _ _).mpr ((equivalent_iff _ _).mpr
          (((mapping_relates _ _).mp hs).trans (project_representative t).symm))⟩

end Fsoa.Fild
