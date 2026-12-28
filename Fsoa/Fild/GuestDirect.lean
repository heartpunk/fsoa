module

public import Fsoa.Slot
public import Fsoa.Fild.Binding

@[expose] public section

namespace Fsoa.Fild.GuestDirect
open Ayxg.QfAbv

/-- `bvBank![prefix, suffix, count, width]` expands indexed names to literal entries. -/
local macro "bvBank![" pre:str "," suffix:str "," count:num "," width:num "]" : term => do
  let mut fields : Array (Lean.TSyntax `term) := #[]
  for i in List.range count.getNat do
    let name := Lean.Syntax.mkStrLit (pre.getString ++ toString i ++ suffix.getString)
    fields := fields.push (← `(⟨$name, .bv $width⟩))
  `([$fields,*])

/-- `equalBank![sourceStart, targetStart, count, width]` expands aligned slot equalities. -/
local macro "equalBank![" source:num "," target:num "," count:num "," width:num "]" : term => do
  let mut fields : Array (Lean.TSyntax `term) := #[]
  for i in List.range count.getNat do
    let a := Lean.Syntax.mkNumLit (toString (source.getNat + i))
    let b := Lean.Syntax.mkNumLit (toString (target.getNat + i))
    fields := fields.push (← `(.eqBv $width (.var (slot[$a])) (.var (slot[$b]))))
  `([$fields,*])

local syntax "lookupBank[" num "," num "](" term ")" : term
local syntax "readBank[" num "," num "," num "," num "](" term ")" : term
/-- `lookupBank[start, count]` and `readBank[count, bytes, base, stride]` expand to an ordinary environment. -/
local macro "directEnv![" xs:term,* "]" : term => do
  let mut result ← `(.nil)
  for x in xs.getElems.reverse do
    match x with
    | `(lookupBank[$start:num, $count:num]($env)) =>
      for i in (List.range count.getNat).reverse do
        let index := Lean.Syntax.mkNumLit (toString (start.getNat + i))
        result ← `(.cons (Env.lookup $env (slot[$index])) $result)
    | `(readBank[$count:num, $bytes:num, $base:num, $stride:num]($memory)) =>
      for i in (List.range count.getNat).reverse do
        let offset := Lean.Syntax.mkNumLit (toString (base.getNat + i * stride.getNat))
        result ← `(.cons (readWord $bytes $memory (cpuBase + $offset)) $result)
    | _ => result ← `(.cons $x $result)
  return result

/-- Remaining direct architectural fields in the agreed AMD64 inventory.
Offsets are from QEMU 11.1.2 CPUArchState, checked with compiled debug layout.
Selectors retain the architectural low16 bits of QEMU's uint32 storage.
CR8 and flags have separate representation mappings. No APX/AMX fields. -/
abbrev Source : Ctx :=
  -- QEMU SIMD and opmask register banks.
  bvBank!["xmm_regs[", "]", 32, 512] ++ bvBank!["opmask_regs[", "]", 8, 64] ++
  -- ES, CS, SS, DS, FS, GS selectors; FS and GS bases; CR0, CR2, CR3, CR4.
  [⟨"segs[0].selector", .bv 16⟩, ⟨"segs[1].selector", .bv 16⟩,
   ⟨"segs[2].selector", .bv 16⟩, ⟨"segs[3].selector", .bv 16⟩,
   ⟨"segs[4].selector", .bv 16⟩, ⟨"segs[5].selector", .bv 16⟩,
   ⟨"segs[4].base", .bv 64⟩, ⟨"segs[5].base", .bv 64⟩,
   ⟨"cr[0]", .bv 64⟩, ⟨"cr[2]", .bv 64⟩, ⟨"cr[3]", .bv 64⟩, ⟨"cr[4]", .bv 64⟩]

abbrev Target : Ctx :=
  bvBank!["zmm", "", 32, 512] ++ bvBank!["k", "", 8, 64] ++
  [⟨"es_seg", .bv 16⟩, ⟨"cs_seg", .bv 16⟩, ⟨"ss_seg", .bv 16⟩,
   ⟨"ds_seg", .bv 16⟩, ⟨"fs_seg", .bv 16⟩, ⟨"gs_seg", .bv 16⟩,
   ⟨"fs", .bv 64⟩, ⟨"gs", .bv 64⟩,
   ⟨"cr0", .bv 64⟩, ⟨"cr2", .bv 64⟩, ⟨"cr3", .bv 64⟩, ⟨"cr4", .bv 64⟩]

def correspondence : Expr (Source ++ Target) .bool :=
  let equalities : List (Expr (Source ++ Target) .bool) :=
    -- SIMD registers; opmasks; segment selectors; bases and control registers.
    equalBank![0, 52, 32, 512] ++ equalBank![32, 84, 8, 64] ++
    equalBank![40, 92, 6, 16] ++ equalBank![46, 98, 6, 64]
  equalities.foldr .boolAnd (.boolLit true)

def project (s : Env Source) : Env Target :=
  directEnv![lookupBank[0, 32](s),   -- SIMD registers
             lookupBank[32, 8](s),   -- opmasks
             lookupBank[40, 6](s),   -- segment selectors
             lookupBank[46, 2](s),   -- FS and GS bases
             lookupBank[48, 4](s)]   -- control registers

def readSource (memory : Mem 64 8) : Env Source :=
  directEnv![readBank[32, 64, 960, 64](memory), -- SIMD registers
             readBank[8, 8, 3080, 8](memory),  -- opmasks
             readBank[6, 2, 312, 24](memory),  -- segment selectors
             readWord 8 memory (cpuBase + 416), -- FS base
             readWord 8 memory (cpuBase + 440), -- GS base
             readWord 8 memory (cpuBase + 552), -- CR0
             readWord 8 memory (cpuBase + 568), -- CR2
             readWord 8 memory (cpuBase + 576), -- CR3
             readWord 8 memory (cpuBase + 584)] -- CR4

namespace InstallDetail

/-- Store a little-endian word, preserving the byte order of the CPU layout. -/
def storeWord (bytes offset : Nat) (value : BitVec (bytes * 8))
    (memory : Mem 64 8) : Mem 64 8 :=
  (List.range bytes).foldl (fun memory byte =>
    Eval.memStore memory (BitVec.ofNat 64 (cpuBase + offset + byte))
      (BitVec.ofNat 8 (value.toNat / 2^(8*byte)))) memory

end InstallDetail
open InstallDetail

/-- Expand a fixed-stride bank into ordered word stores. Slot, offset and
stride are literal numbers, so each generated store has a concrete type. -/
local macro "storeBank![" state:term ";" memory:term ";" "slots" start:num
    "count" count:num ";" "bytes" bytes:num ";" "offset" base:num
    "stride" stride:num "]" : term => do
  let mut result := memory
  for i in List.range count.getNat do
    let index := Lean.Syntax.mkNumLit (toString (start.getNat + i))
    let offset := Lean.Syntax.mkNumLit (toString (base.getNat + i * stride.getNat))
    result ← `(storeWord $bytes $offset (Env.lookup $state (slot[$index])) $result)
  return result

/-- Every direct slot is installed into its actual guest CPU-object storage. -/
def installSource (state : Env Source) (memory : Mem 64 8) : Mem 64 8 :=
  let memory := storeBank![state; memory; slots 0 count 32; bytes 64; offset 960 stride 64]
  let memory := storeBank![state; memory; slots 32 count 8; bytes 8; offset 3080 stride 8]
  -- Segment selectors (ES, CS, SS, DS, FS, GS).
  let memory := storeBank![state; memory; slots 40 count 6; bytes 2; offset 312 stride 24]
  -- FS and GS bases
  let memory := storeWord 8 416 (Env.lookup state (slot[46])) memory
  let memory := storeWord 8 440 (Env.lookup state (slot[47])) memory
  -- Control registers (CR0, CR2, CR3, CR4)
  let memory := storeWord 8 552 (Env.lookup state (slot[48])) memory
  let memory := storeWord 8 568 (Env.lookup state (slot[49])) memory
  let memory := storeWord 8 576 (Env.lookup state (slot[50])) memory
  let memory := storeWord 8 584 (Env.lookup state (slot[51])) memory
  memory

variable [FPInterpretation]
set_option maxRecDepth 10000 in
set_option maxHeartbeats 2000000 in
theorem correspondence_iff (s : Env Source) (t : Env Target) :
    Eval.evalBool (pairEnv s t) correspondence = true ↔ project s = t := by
  match s with
  | env![s0, s1, s2, s3, s4, s5, s6, s7, s8, s9,
      s10, s11, s12, s13, s14, s15, s16, s17, s18, s19,
      s20, s21, s22, s23, s24, s25, s26, s27, s28, s29,
      s30, s31, s32, s33, s34, s35, s36, s37, s38, s39,
      s40, s41, s42, s43, s44, s45, s46, s47, s48, s49,
      s50, s51] =>
    match t with
    | env![t0, t1, t2, t3, t4, t5, t6, t7, t8, t9,
        t10, t11, t12, t13, t14, t15, t16, t17, t18, t19,
        t20, t21, t22, t23, t24, t25, t26, t27, t28, t29,
        t30, t31, t32, t33, t34, t35, t36, t37, t38, t39,
        t40, t41, t42, t43, t44, t45, t46, t47, t48, t49,
        t50, t51] =>
      simp [Source, Target, correspondence, project, pairEnv, Eval.evalBool, Eval.eval, Env.lookup]

end Fsoa.Fild.GuestDirect
