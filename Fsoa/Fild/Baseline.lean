module

public import Fsoa.Slot
public import Fsoa.VarCases
public import Fsoa.Fild.Binding

@[expose] public section

namespace Fsoa.Fild
open Ayxg.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
private theorem env_ext : {Γ : Ctx} → (a b : Env Γ) →
    (∀ (sort : TermSort) (v : Var Γ sort), Env.lookup a v = Env.lookup b v) → a = b
  | [], .nil, .nil, _ => rfl
  | d :: _, .cons av tailA, .cons bv tailB, h => by
      have hv : av = bv := h d.sort .here
      have ht : tailA = tailB := env_ext tailA tailB (fun sort v => h sort (.there v))
      cases hv
      cases ht
      rfl

private theorem repack16 (x : BitVec 16) :
    readWord 2 (Mem.ofFn fun a => BitVec.extractLsb' (8*a.toNat) 8 x) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

private theorem repack32 (x : BitVec 32) :
    readWord 4 (Mem.ofFn fun a => BitVec.extractLsb' (8*a.toNat) 8 x) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

private theorem repack64 (x : BitVec 64) :
    readWord 8 (Mem.ofFn fun a => BitVec.extractLsb' (8*a.toNat) 8 x) 0 = x := by
  simp [readWord, List.range_succ]
  bv_decide

theorem initialMemory_readback (state : Env Qemu) :
    readX87Memory (initialMemory state) = state := by
  apply env_ext
  intro sort v
  var_cases v using [
    repack64 (Env.lookup state (slot[0])),
    repack64 (Env.lookup state (slot[1])),
    repack64 (Env.lookup state (slot[2])),
    repack64 (Env.lookup state (slot[3])),
    repack64 (Env.lookup state (slot[4])),
    repack64 (Env.lookup state (slot[5])),
    repack64 (Env.lookup state (slot[6])),
    repack64 (Env.lookup state (slot[7])),
    repack16 (Env.lookup state (slot[8])),
    repack16 (Env.lookup state (slot[9])),
    repack16 (Env.lookup state (slot[10])),
    repack16 (Env.lookup state (slot[11])),
    repack16 (Env.lookup state (slot[12])),
    repack16 (Env.lookup state (slot[13])),
    repack16 (Env.lookup state (slot[14])),
    repack16 (Env.lookup state (slot[15])),
    repack32 (Env.lookup state (slot[16])),
    repack64 (Env.lookup state (slot[17])),
    repack16 (Env.lookup state (slot[18])),
    repack16 (Env.lookup state (slot[19])),
    repack16 (Env.lookup state (slot[20])),
    repack16 (Env.lookup state (slot[21])),
    repack16 (Env.lookup state (slot[22])),
    repack64 (Env.lookup state (slot[23])),
    repack64 (Env.lookup state (slot[24])),
    repack64 (Env.lookup state (slot[25])),
    repack64 (Env.lookup state (slot[26])),
    repack16 (Env.lookup state (slot[27]))]

theorem sourceEntry_readback (input : Input) (state : Env Qemu) :
    sourceRead (sourceEntry input state) = state :=
  initialMemory_readback state

end Fsoa.Fild
