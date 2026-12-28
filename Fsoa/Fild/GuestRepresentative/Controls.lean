module

public import Fsoa.Fild.GuestRepresentative.Data
public import Fsoa.Fild.GuestRepresentative.Bytes

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

theorem cpuImage_control_raw (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestControl.readSource (cpuImage gpr direct control flags cr8 x87) =
      controlSource control := by
  simp (disch := (simp only [cpuBase]; omega)) only [GuestControl.readSource, controlSource, cpuImage,
    readWord_overlay_disjoint, readWord_overlay_same, repack4, repack8]

theorem cpuImage_flags_raw (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestFlags.readSource (cpuImage gpr direct control flags cr8 x87) =
      flagsSource control flags := by
  simp (disch := (simp only [cpuBase]; omega)) only [GuestFlags.readSource, flagsSource, cpuImage,
    readWord_overlay_disjoint, readWord_overlay_same, repack4, repack8]

private theorem bit_cases (x : BitVec 64) (bound : x.toNat < 2) : x = 0 ∨ x = 1 := by
  have cases : x.toNat = 0 ∨ x.toNat = 1 := by omega
  rcases cases with h | h
  · exact Or.inl (BitVec.eq_of_toNat_eq h)
  · exact Or.inr (BitVec.eq_of_toNat_eq h)

private theorem rounding_cases (x : BitVec 64) (bound : x.toNat < 4) :
    x = 0 ∨ x = 1 ∨ x = 2 ∨ x = 3 := by
  have cases : x.toNat = 0 ∨ x.toNat = 1 ∨ x.toNat = 2 ∨ x.toNat = 3 := by omega
  rcases cases with h | h | h | h
  · exact Or.inl (BitVec.eq_of_toNat_eq h)
  · exact Or.inr (Or.inl (BitVec.eq_of_toNat_eq h))
  · exact Or.inr (Or.inr (Or.inl (BitVec.eq_of_toNat_eq h)))
  · exact Or.inr (Or.inr (Or.inr (BitVec.eq_of_toNat_eq h)))

theorem controlSource_correct (control : Env GuestControl.Target)
    (valid : GuestControl.ValidTarget control) :
    GuestControl.project (controlSource control) = control := by
  match control with
  | env![d, ac, id, rounding] =>
    simp only [GuestControl.ValidTarget, Env.lookup] at valid
    rcases valid with ⟨hd, ha, hi, hr⟩
    have acCases := bit_cases ac ha
    have idCases := bit_cases id hi
    have roundCases := rounding_cases rounding hr
    rcases hd with rfl | rfl <;> rcases acCases with rfl | rfl <;>
      rcases idCases with rfl | rfl <;> rcases roundCases with rfl | rfl | rfl | rfl <;>
      simp [GuestControl.project, controlSource, GuestControl.direction,
        GuestControl.alignmentCheck, GuestControl.identification, GuestControl.rounding,
        Eval.eval, Env.lookup]

private theorem flags_word_roundtrip (extra : BitVec 64)
    (cf zf sf ofl pf af : BitVec 1) (clear : extra &&& 0x8d5 = 0) :
    let word := extra ||| (cf.zeroExtend 64 ||| (zf.zeroExtend 64 <<< 6) |||
      (sf.zeroExtend 64 <<< 7) ||| (ofl.zeroExtend 64 <<< 11) |||
      (pf.zeroExtend 64 <<< 2) ||| (af.zeroExtend 64 <<< 4))
    word.extractLsb' 0 1 = cf ∧ word.extractLsb' 6 1 = zf ∧
    word.extractLsb' 7 1 = sf ∧ word.extractLsb' 11 1 = ofl ∧
    word.extractLsb' 2 1 = pf ∧ word.extractLsb' 4 1 = af := by
  bv_decide

theorem flagsSource_correct (control : Env GuestControl.Target)
    (flags : Env GuestFlags.Target) (valid : GuestControl.ValidTarget control) :
    GuestFlags.project (flagsSource control flags) = flags := by
  match control with
  | env![d, ac, id, rounding] =>
    match flags with
    | env![cf, zf, sf, ofl, pf, af] =>
      simp only [GuestControl.ValidTarget, Env.lookup] at valid
      rcases valid with ⟨_, ha, hi, _⟩
      have acCases := bit_cases ac ha
      have idCases := bit_cases id hi
      simp [flagsSource, GuestFlags.project_eflags]
      rcases acCases with rfl | rfl <;> rcases idCases with rfl | rfl <;>
        exact flags_word_roundtrip _ cf zf sf ofl pf af (by rfl)

theorem cr8Source_correct (cr8 : Env GuestCr8.Target)
    (valid : Eval.evalBool cr8 GuestCr8.targetValid = true) :
    GuestCr8.project (cr8Source cr8) = cr8 := by
  cases cr8 with | cons value rest =>
  cases rest
  have bound : value.toNat < 16 := by
    simpa [GuestCr8.targetValid, Eval.evalBool, Eval.eval, Env.lookup,
      BitVec.ult] using valid
  simp [GuestCr8.project, cr8Source, GuestCr8.decoded, Eval.eval,
    Eval.BvBinOp.apply, Env.lookup]
  apply BitVec.eq_of_toNat_eq
  simp [BitVec.toNat_setWidth,
    Nat.mod_eq_of_lt bound, Nat.mod_eq_of_lt (show value.toNat < 2^32 by omega)]
  exact value.isLt

theorem cpuImage_cr8_raw (ram : GuestPreparation.RAM)
    (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) :
    GuestCr8.readSource ram (cpuImage gpr direct control flags cr8 x87) =
      cr8Source cr8 := by
  have hf : readWord 4 (cpuImage gpr direct control flags cr8 x87) (cpuBase + 308) =
      (8 : BitVec 32) := repack4 8
  have hc : readWord 4 (cpuImage gpr direct control flags cr8 x87) (cpuBase + 13616) =
      (Env.lookup cr8 .here).extractLsb' 0 32 :=
    repack4 ((Env.lookup cr8 .here).extractLsb' 0 32)
  simp [GuestCr8.readSource, GuestCr8.virtualInterrupts, hf, hc, cr8Source]

end Fsoa.Fild.GuestRepresentative
