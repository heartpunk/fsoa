module

public import Fsoa.Slot
public import Fsoa.Fild.SourceHost
public import Fsoa.Fild.Mapping
public import Std.Tactic.BVDecide

@[expose] public section

set_option maxRecDepth 10000
namespace Fsoa.Fild
open Ayxg.QfAbv Ayxg.LTS.QfAbv
open SourceData

theorem lookup_cons_here {d : Decl} {Γ : Ctx} (value : Denote d.sort) (rest : Env Γ) :
    Env.lookup (.cons value rest) .here = value := rfl

theorem lookup_cons_there {d : Decl} {Γ : Ctx} {s : TermSort}
    (value : Denote d.sort) (rest : Env Γ) (v : Var Γ s) :
    Env.lookup (.cons value rest) (.there v) = Env.lookup rest v := rfl

variable [FPInterpretation]
abbrev Input := BitVec 64
def cpuBase : Nat := 0x10000000
def stackTop : Nat := 0x20010008
def returnPC : Nat := 0x1000
/-- Concrete little-endian byte composition; no numeric FP conversion. -/
def readWord (n : Nat) (m : Mem 64 8) (address : Nat) : BitVec (8*n) :=
  (List.range n).foldl (fun word i => word |||
    ((m (BitVec.ofNat 64 (address+i))).zeroExtend (8*n) <<< (8*i))) 0
/-- Pin the helper object's exact byte layout and both compiled dispatch tables.
All other initial bytes are zero, including host stack scratch and padding.
This is a fixed helper harness, not a whole-machine memory quantification. -/
def initialMemory (state : Env Qemu) : Mem 64 8 := Mem.ofFn fun address =>
  if address.toNat == 268436208 then BitVec.extractLsb 7 0 (Env.lookup state (slot[0])) else
  if address.toNat == 268436209 then BitVec.extractLsb 15 8 (Env.lookup state (slot[0])) else
  if address.toNat == 268436210 then BitVec.extractLsb 23 16 (Env.lookup state (slot[0])) else
  if address.toNat == 268436211 then BitVec.extractLsb 31 24 (Env.lookup state (slot[0])) else
  if address.toNat == 268436212 then BitVec.extractLsb 39 32 (Env.lookup state (slot[0])) else
  if address.toNat == 268436213 then BitVec.extractLsb 47 40 (Env.lookup state (slot[0])) else
  if address.toNat == 268436214 then BitVec.extractLsb 55 48 (Env.lookup state (slot[0])) else
  if address.toNat == 268436215 then BitVec.extractLsb 63 56 (Env.lookup state (slot[0])) else
  if address.toNat == 268436224 then BitVec.extractLsb 7 0 (Env.lookup state (slot[1])) else
  if address.toNat == 268436225 then BitVec.extractLsb 15 8 (Env.lookup state (slot[1])) else
  if address.toNat == 268436226 then BitVec.extractLsb 23 16 (Env.lookup state (slot[1])) else
  if address.toNat == 268436227 then BitVec.extractLsb 31 24 (Env.lookup state (slot[1])) else
  if address.toNat == 268436228 then BitVec.extractLsb 39 32 (Env.lookup state (slot[1])) else
  if address.toNat == 268436229 then BitVec.extractLsb 47 40 (Env.lookup state (slot[1])) else
  if address.toNat == 268436230 then BitVec.extractLsb 55 48 (Env.lookup state (slot[1])) else
  if address.toNat == 268436231 then BitVec.extractLsb 63 56 (Env.lookup state (slot[1])) else
  if address.toNat == 268436240 then BitVec.extractLsb 7 0 (Env.lookup state (slot[2])) else
  if address.toNat == 268436241 then BitVec.extractLsb 15 8 (Env.lookup state (slot[2])) else
  if address.toNat == 268436242 then BitVec.extractLsb 23 16 (Env.lookup state (slot[2])) else
  if address.toNat == 268436243 then BitVec.extractLsb 31 24 (Env.lookup state (slot[2])) else
  if address.toNat == 268436244 then BitVec.extractLsb 39 32 (Env.lookup state (slot[2])) else
  if address.toNat == 268436245 then BitVec.extractLsb 47 40 (Env.lookup state (slot[2])) else
  if address.toNat == 268436246 then BitVec.extractLsb 55 48 (Env.lookup state (slot[2])) else
  if address.toNat == 268436247 then BitVec.extractLsb 63 56 (Env.lookup state (slot[2])) else
  if address.toNat == 268436256 then BitVec.extractLsb 7 0 (Env.lookup state (slot[3])) else
  if address.toNat == 268436257 then BitVec.extractLsb 15 8 (Env.lookup state (slot[3])) else
  if address.toNat == 268436258 then BitVec.extractLsb 23 16 (Env.lookup state (slot[3])) else
  if address.toNat == 268436259 then BitVec.extractLsb 31 24 (Env.lookup state (slot[3])) else
  if address.toNat == 268436260 then BitVec.extractLsb 39 32 (Env.lookup state (slot[3])) else
  if address.toNat == 268436261 then BitVec.extractLsb 47 40 (Env.lookup state (slot[3])) else
  if address.toNat == 268436262 then BitVec.extractLsb 55 48 (Env.lookup state (slot[3])) else
  if address.toNat == 268436263 then BitVec.extractLsb 63 56 (Env.lookup state (slot[3])) else
  if address.toNat == 268436272 then BitVec.extractLsb 7 0 (Env.lookup state (slot[4])) else
  if address.toNat == 268436273 then BitVec.extractLsb 15 8 (Env.lookup state (slot[4])) else
  if address.toNat == 268436274 then BitVec.extractLsb 23 16 (Env.lookup state (slot[4])) else
  if address.toNat == 268436275 then BitVec.extractLsb 31 24 (Env.lookup state (slot[4])) else
  if address.toNat == 268436276 then BitVec.extractLsb 39 32 (Env.lookup state (slot[4])) else
  if address.toNat == 268436277 then BitVec.extractLsb 47 40 (Env.lookup state (slot[4])) else
  if address.toNat == 268436278 then BitVec.extractLsb 55 48 (Env.lookup state (slot[4])) else
  if address.toNat == 268436279 then BitVec.extractLsb 63 56 (Env.lookup state (slot[4])) else
  if address.toNat == 268436288 then BitVec.extractLsb 7 0 (Env.lookup state (slot[5])) else
  if address.toNat == 268436289 then BitVec.extractLsb 15 8 (Env.lookup state (slot[5])) else
  if address.toNat == 268436290 then BitVec.extractLsb 23 16 (Env.lookup state (slot[5])) else
  if address.toNat == 268436291 then BitVec.extractLsb 31 24 (Env.lookup state (slot[5])) else
  if address.toNat == 268436292 then BitVec.extractLsb 39 32 (Env.lookup state (slot[5])) else
  if address.toNat == 268436293 then BitVec.extractLsb 47 40 (Env.lookup state (slot[5])) else
  if address.toNat == 268436294 then BitVec.extractLsb 55 48 (Env.lookup state (slot[5])) else
  if address.toNat == 268436295 then BitVec.extractLsb 63 56 (Env.lookup state (slot[5])) else
  if address.toNat == 268436304 then BitVec.extractLsb 7 0 (Env.lookup state (slot[6])) else
  if address.toNat == 268436305 then BitVec.extractLsb 15 8 (Env.lookup state (slot[6])) else
  if address.toNat == 268436306 then BitVec.extractLsb 23 16 (Env.lookup state (slot[6])) else
  if address.toNat == 268436307 then BitVec.extractLsb 31 24 (Env.lookup state (slot[6])) else
  if address.toNat == 268436308 then BitVec.extractLsb 39 32 (Env.lookup state (slot[6])) else
  if address.toNat == 268436309 then BitVec.extractLsb 47 40 (Env.lookup state (slot[6])) else
  if address.toNat == 268436310 then BitVec.extractLsb 55 48 (Env.lookup state (slot[6])) else
  if address.toNat == 268436311 then BitVec.extractLsb 63 56 (Env.lookup state (slot[6])) else
  if address.toNat == 268436320 then BitVec.extractLsb 7 0 (Env.lookup state (slot[7])) else
  if address.toNat == 268436321 then BitVec.extractLsb 15 8 (Env.lookup state (slot[7])) else
  if address.toNat == 268436322 then BitVec.extractLsb 23 16 (Env.lookup state (slot[7])) else
  if address.toNat == 268436323 then BitVec.extractLsb 31 24 (Env.lookup state (slot[7])) else
  if address.toNat == 268436324 then BitVec.extractLsb 39 32 (Env.lookup state (slot[7])) else
  if address.toNat == 268436325 then BitVec.extractLsb 47 40 (Env.lookup state (slot[7])) else
  if address.toNat == 268436326 then BitVec.extractLsb 55 48 (Env.lookup state (slot[7])) else
  if address.toNat == 268436327 then BitVec.extractLsb 63 56 (Env.lookup state (slot[7])) else
  if address.toNat == 268436216 then BitVec.extractLsb 7 0 (Env.lookup state (slot[8])) else
  if address.toNat == 268436217 then BitVec.extractLsb 15 8 (Env.lookup state (slot[8])) else
  if address.toNat == 268436232 then BitVec.extractLsb 7 0 (Env.lookup state (slot[9])) else
  if address.toNat == 268436233 then BitVec.extractLsb 15 8 (Env.lookup state (slot[9])) else
  if address.toNat == 268436248 then BitVec.extractLsb 7 0 (Env.lookup state (slot[10])) else
  if address.toNat == 268436249 then BitVec.extractLsb 15 8 (Env.lookup state (slot[10])) else
  if address.toNat == 268436264 then BitVec.extractLsb 7 0 (Env.lookup state (slot[11])) else
  if address.toNat == 268436265 then BitVec.extractLsb 15 8 (Env.lookup state (slot[11])) else
  if address.toNat == 268436280 then BitVec.extractLsb 7 0 (Env.lookup state (slot[12])) else
  if address.toNat == 268436281 then BitVec.extractLsb 15 8 (Env.lookup state (slot[12])) else
  if address.toNat == 268436296 then BitVec.extractLsb 7 0 (Env.lookup state (slot[13])) else
  if address.toNat == 268436297 then BitVec.extractLsb 15 8 (Env.lookup state (slot[13])) else
  if address.toNat == 268436312 then BitVec.extractLsb 7 0 (Env.lookup state (slot[14])) else
  if address.toNat == 268436313 then BitVec.extractLsb 15 8 (Env.lookup state (slot[14])) else
  if address.toNat == 268436328 then BitVec.extractLsb 7 0 (Env.lookup state (slot[15])) else
  if address.toNat == 268436329 then BitVec.extractLsb 15 8 (Env.lookup state (slot[15])) else
  if address.toNat == 268436192 then BitVec.extractLsb 7 0 (Env.lookup state (slot[16])) else
  if address.toNat == 268436193 then BitVec.extractLsb 15 8 (Env.lookup state (slot[16])) else
  if address.toNat == 268436194 then BitVec.extractLsb 23 16 (Env.lookup state (slot[16])) else
  if address.toNat == 268436195 then BitVec.extractLsb 31 24 (Env.lookup state (slot[16])) else
  if address.toNat == 268436200 then BitVec.extractLsb 7 0 (Env.lookup state (slot[17])) else
  if address.toNat == 268436201 then BitVec.extractLsb 15 8 (Env.lookup state (slot[17])) else
  if address.toNat == 268436202 then BitVec.extractLsb 23 16 (Env.lookup state (slot[17])) else
  if address.toNat == 268436203 then BitVec.extractLsb 31 24 (Env.lookup state (slot[17])) else
  if address.toNat == 268436204 then BitVec.extractLsb 39 32 (Env.lookup state (slot[17])) else
  if address.toNat == 268436205 then BitVec.extractLsb 47 40 (Env.lookup state (slot[17])) else
  if address.toNat == 268436206 then BitVec.extractLsb 55 48 (Env.lookup state (slot[17])) else
  if address.toNat == 268436207 then BitVec.extractLsb 63 56 (Env.lookup state (slot[17])) else
  if address.toNat == 268436196 then BitVec.extractLsb 7 0 (Env.lookup state (slot[18])) else
  if address.toNat == 268436197 then BitVec.extractLsb 15 8 (Env.lookup state (slot[18])) else
  if address.toNat == 268436198 then BitVec.extractLsb 7 0 (Env.lookup state (slot[19])) else
  if address.toNat == 268436199 then BitVec.extractLsb 15 8 (Env.lookup state (slot[19])) else
  if address.toNat == 268436336 then BitVec.extractLsb 7 0 (Env.lookup state (slot[20])) else
  if address.toNat == 268436337 then BitVec.extractLsb 15 8 (Env.lookup state (slot[20])) else
  if address.toNat == 268436338 then BitVec.extractLsb 7 0 (Env.lookup state (slot[21])) else
  if address.toNat == 268436339 then BitVec.extractLsb 15 8 (Env.lookup state (slot[21])) else
  if address.toNat == 268436340 then BitVec.extractLsb 7 0 (Env.lookup state (slot[22])) else
  if address.toNat == 268436341 then BitVec.extractLsb 15 8 (Env.lookup state (slot[22])) else
  if address.toNat == 268436344 then BitVec.extractLsb 7 0 (Env.lookup state (slot[23])) else
  if address.toNat == 268436345 then BitVec.extractLsb 15 8 (Env.lookup state (slot[23])) else
  if address.toNat == 268436346 then BitVec.extractLsb 23 16 (Env.lookup state (slot[23])) else
  if address.toNat == 268436347 then BitVec.extractLsb 31 24 (Env.lookup state (slot[23])) else
  if address.toNat == 268436348 then BitVec.extractLsb 39 32 (Env.lookup state (slot[23])) else
  if address.toNat == 268436349 then BitVec.extractLsb 47 40 (Env.lookup state (slot[23])) else
  if address.toNat == 268436350 then BitVec.extractLsb 55 48 (Env.lookup state (slot[23])) else
  if address.toNat == 268436351 then BitVec.extractLsb 63 56 (Env.lookup state (slot[23])) else
  if address.toNat == 268436352 then BitVec.extractLsb 7 0 (Env.lookup state (slot[24])) else
  if address.toNat == 268436353 then BitVec.extractLsb 15 8 (Env.lookup state (slot[24])) else
  if address.toNat == 268436354 then BitVec.extractLsb 23 16 (Env.lookup state (slot[24])) else
  if address.toNat == 268436355 then BitVec.extractLsb 31 24 (Env.lookup state (slot[24])) else
  if address.toNat == 268436356 then BitVec.extractLsb 39 32 (Env.lookup state (slot[24])) else
  if address.toNat == 268436357 then BitVec.extractLsb 47 40 (Env.lookup state (slot[24])) else
  if address.toNat == 268436358 then BitVec.extractLsb 55 48 (Env.lookup state (slot[24])) else
  if address.toNat == 268436359 then BitVec.extractLsb 63 56 (Env.lookup state (slot[24])) else
  if address.toNat == 268436360 then BitVec.extractLsb 7 0 (Env.lookup state (slot[25])) else
  if address.toNat == 268436361 then BitVec.extractLsb 15 8 (Env.lookup state (slot[25])) else
  if address.toNat == 268436362 then BitVec.extractLsb 23 16 (Env.lookup state (slot[25])) else
  if address.toNat == 268436363 then BitVec.extractLsb 31 24 (Env.lookup state (slot[25])) else
  if address.toNat == 268436364 then BitVec.extractLsb 39 32 (Env.lookup state (slot[25])) else
  if address.toNat == 268436365 then BitVec.extractLsb 47 40 (Env.lookup state (slot[25])) else
  if address.toNat == 268436366 then BitVec.extractLsb 55 48 (Env.lookup state (slot[25])) else
  if address.toNat == 268436367 then BitVec.extractLsb 63 56 (Env.lookup state (slot[25])) else
  if address.toNat == 268436368 then BitVec.extractLsb 7 0 (Env.lookup state (slot[26])) else
  if address.toNat == 268436369 then BitVec.extractLsb 15 8 (Env.lookup state (slot[26])) else
  if address.toNat == 268436370 then BitVec.extractLsb 23 16 (Env.lookup state (slot[26])) else
  if address.toNat == 268436371 then BitVec.extractLsb 31 24 (Env.lookup state (slot[26])) else
  if address.toNat == 268436372 then BitVec.extractLsb 39 32 (Env.lookup state (slot[26])) else
  if address.toNat == 268436373 then BitVec.extractLsb 47 40 (Env.lookup state (slot[26])) else
  if address.toNat == 268436374 then BitVec.extractLsb 55 48 (Env.lookup state (slot[26])) else
  if address.toNat == 268436375 then BitVec.extractLsb 63 56 (Env.lookup state (slot[26])) else
  if address.toNat == 268436376 then BitVec.extractLsb 7 0 (Env.lookup state (slot[27])) else
  if address.toNat == 268436377 then BitVec.extractLsb 15 8 (Env.lookup state (slot[27])) else
  if address.toNat == 16439892 then BitVec.ofNat 8 242 else
  if address.toNat == 16439893 then BitVec.ofNat 8 137 else
  if address.toNat == 16439894 then BitVec.ofNat 8 127 else
  if address.toNat == 16439895 then BitVec.ofNat 8 255 else
  if address.toNat == 16439896 then BitVec.ofNat 8 44 else
  if address.toNat == 16439897 then BitVec.ofNat 8 138 else
  if address.toNat == 16439898 then BitVec.ofNat 8 127 else
  if address.toNat == 16439899 then BitVec.ofNat 8 255 else
  if address.toNat == 16439900 then BitVec.ofNat 8 76 else
  if address.toNat == 16439901 then BitVec.ofNat 8 138 else
  if address.toNat == 16439902 then BitVec.ofNat 8 127 else
  if address.toNat == 16439903 then BitVec.ofNat 8 255 else
  if address.toNat == 16439904 then BitVec.ofNat 8 28 else
  if address.toNat == 16439905 then BitVec.ofNat 8 138 else
  if address.toNat == 16439906 then BitVec.ofNat 8 127 else
  if address.toNat == 16439907 then BitVec.ofNat 8 255 else
  if address.toNat == 16439908 then BitVec.ofNat 8 12 else
  if address.toNat == 16439909 then BitVec.ofNat 8 138 else
  if address.toNat == 16439910 then BitVec.ofNat 8 127 else
  if address.toNat == 16439911 then BitVec.ofNat 8 255 else
  if address.toNat == 16439912 then BitVec.ofNat 8 68 else
  if address.toNat == 16439913 then BitVec.ofNat 8 137 else
  if address.toNat == 16439914 then BitVec.ofNat 8 127 else
  if address.toNat == 16439915 then BitVec.ofNat 8 255 else
  if address.toNat == 16439916 then BitVec.ofNat 8 74 else
  if address.toNat == 16439917 then BitVec.ofNat 8 137 else
  if address.toNat == 16439918 then BitVec.ofNat 8 127 else
  if address.toNat == 16439919 then BitVec.ofNat 8 255 else
  if address.toNat == 16439920 then BitVec.ofNat 8 236 else
  if address.toNat == 16439921 then BitVec.ofNat 8 137 else
  if address.toNat == 16439922 then BitVec.ofNat 8 127 else
  if address.toNat == 16439923 then BitVec.ofNat 8 255 else
  if address.toNat == 16440012 then BitVec.ofNat 8 52 else
  if address.toNat == 16440013 then BitVec.ofNat 8 181 else
  if address.toNat == 16440014 then BitVec.ofNat 8 127 else
  if address.toNat == 16440015 then BitVec.ofNat 8 255 else
  if address.toNat == 16440016 then BitVec.ofNat 8 244 else
  if address.toNat == 16440017 then BitVec.ofNat 8 181 else
  if address.toNat == 16440018 then BitVec.ofNat 8 127 else
  if address.toNat == 16440019 then BitVec.ofNat 8 255 else
  if address.toNat == 16440020 then BitVec.ofNat 8 212 else
  if address.toNat == 16440021 then BitVec.ofNat 8 181 else
  if address.toNat == 16440022 then BitVec.ofNat 8 127 else
  if address.toNat == 16440023 then BitVec.ofNat 8 255 else
  if address.toNat == 16440024 then BitVec.ofNat 8 100 else
  if address.toNat == 16440025 then BitVec.ofNat 8 181 else
  if address.toNat == 16440026 then BitVec.ofNat 8 127 else
  if address.toNat == 16440027 then BitVec.ofNat 8 255 else
  if address.toNat == 16440028 then BitVec.ofNat 8 156 else
  if address.toNat == 16440029 then BitVec.ofNat 8 181 else
  if address.toNat == 16440030 then BitVec.ofNat 8 127 else
  if address.toNat == 16440031 then BitVec.ofNat 8 255 else
  if address.toNat == 16440032 then BitVec.ofNat 8 172 else
  if address.toNat == 16440033 then BitVec.ofNat 8 181 else
  if address.toNat == 16440034 then BitVec.ofNat 8 127 else
  if address.toNat == 16440035 then BitVec.ofNat 8 255 else
  if address.toNat == 16440036 then BitVec.ofNat 8 100 else
  if address.toNat == 16440037 then BitVec.ofNat 8 180 else
  if address.toNat == 16440038 then BitVec.ofNat 8 127 else
  if address.toNat == 16440039 then BitVec.ofNat 8 255 else
  if address.toNat == 16440040 then BitVec.ofNat 8 116 else
  if address.toNat == 16440041 then BitVec.ofNat 8 181 else
  if address.toNat == 16440042 then BitVec.ofNat 8 127 else
  if address.toNat == 16440043 then BitVec.ofNat 8 255 else
  if address.toNat == 536936456 then BitVec.ofNat 8 0 else
  if address.toNat == 536936457 then BitVec.ofNat 8 16 else
  if 536936458 ≤ address.toNat ∧ address.toNat ≤ 536936463 then BitVec.ofNat 8 0 else
  if address.toNat == 16441904 then BitVec.ofNat 8 102 else
  if address.toNat == 16441905 then BitVec.ofNat 8 108 else
  if address.toNat == 16441906 then BitVec.ofNat 8 111 else
  if address.toNat == 16441907 then BitVec.ofNat 8 97 else
  if address.toNat == 16441908 then BitVec.ofNat 8 116 else
  if address.toNat == 16441909 then BitVec.ofNat 8 120 else
  if address.toNat == 16441910 then BitVec.ofNat 8 56 else
  if address.toNat == 16441911 then BitVec.ofNat 8 48 else
  if address.toNat == 16441912 then BitVec.ofNat 8 95 else
  if address.toNat == 16441913 then BitVec.ofNat 8 114 else
  if address.toNat == 16441914 then BitVec.ofNat 8 111 else
  if address.toNat == 16441915 then BitVec.ofNat 8 117 else
  if address.toNat == 16441916 then BitVec.ofNat 8 110 else
  if address.toNat == 16441917 then BitVec.ofNat 8 100 else
  if address.toNat == 16441918 then BitVec.ofNat 8 95 else
  if address.toNat == 16441919 then BitVec.ofNat 8 112 else
  if address.toNat == 16441920 then BitVec.ofNat 8 97 else
  if address.toNat == 16441921 then BitVec.ofNat 8 99 else
  if address.toNat == 16441922 then BitVec.ofNat 8 107 else
  if address.toNat == 16441923 then BitVec.ofNat 8 95 else
  if address.toNat == 16441924 then BitVec.ofNat 8 99 else
  if address.toNat == 16441925 then BitVec.ofNat 8 97 else
  if address.toNat == 16441926 then BitVec.ofNat 8 110 else
  if address.toNat == 16441927 then BitVec.ofNat 8 111 else
  if address.toNat == 16441928 then BitVec.ofNat 8 110 else
  if address.toNat == 16441929 then BitVec.ofNat 8 105 else
  if address.toNat == 16441930 then BitVec.ofNat 8 99 else
  if address.toNat == 16441931 then BitVec.ofNat 8 97 else
  if address.toNat == 16441932 then BitVec.ofNat 8 108 else
  if address.toNat == 16441933 then BitVec.ofNat 8 0 else
  if address.toNat == 16442032 then BitVec.ofNat 8 112 else
  if address.toNat == 16442033 then BitVec.ofNat 8 97 else
  if address.toNat == 16442034 then BitVec.ofNat 8 114 else
  if address.toNat == 16442035 then BitVec.ofNat 8 116 else
  if address.toNat == 16442036 then BitVec.ofNat 8 115 else
  if address.toNat == 16442037 then BitVec.ofNat 8 49 else
  if address.toNat == 16442038 then BitVec.ofNat 8 50 else
  if address.toNat == 16442039 then BitVec.ofNat 8 56 else
  if address.toNat == 16442040 then BitVec.ofNat 8 95 else
  if address.toNat == 16442041 then BitVec.ofNat 8 117 else
  if address.toNat == 16442042 then BitVec.ofNat 8 110 else
  if address.toNat == 16442043 then BitVec.ofNat 8 99 else
  if address.toNat == 16442044 then BitVec.ofNat 8 97 else
  if address.toNat == 16442045 then BitVec.ofNat 8 110 else
  if address.toNat == 16442046 then BitVec.ofNat 8 111 else
  if address.toNat == 16442047 then BitVec.ofNat 8 110 else
  if address.toNat == 16442048 then BitVec.ofNat 8 95 else
  if address.toNat == 16442049 then BitVec.ofNat 8 110 else
  if address.toNat == 16442050 then BitVec.ofNat 8 111 else
  if address.toNat == 16442051 then BitVec.ofNat 8 114 else
  if address.toNat == 16442052 then BitVec.ofNat 8 109 else
  if address.toNat == 16442053 then BitVec.ofNat 8 97 else
  if address.toNat == 16442054 then BitVec.ofNat 8 108 else
  if address.toNat == 16442055 then BitVec.ofNat 8 0 else
  if address.toNat == 16442160 then BitVec.ofNat 8 112 else
  if address.toNat == 16442161 then BitVec.ofNat 8 97 else
  if address.toNat == 16442162 then BitVec.ofNat 8 114 else
  if address.toNat == 16442163 then BitVec.ofNat 8 116 else
  if address.toNat == 16442164 then BitVec.ofNat 8 115 else
  if address.toNat == 16442165 then BitVec.ofNat 8 54 else
  if address.toNat == 16442166 then BitVec.ofNat 8 52 else
  if address.toNat == 16442167 then BitVec.ofNat 8 95 else
  if address.toNat == 16442168 then BitVec.ofNat 8 117 else
  if address.toNat == 16442169 then BitVec.ofNat 8 110 else
  if address.toNat == 16442170 then BitVec.ofNat 8 99 else
  if address.toNat == 16442171 then BitVec.ofNat 8 97 else
  if address.toNat == 16442172 then BitVec.ofNat 8 110 else
  if address.toNat == 16442173 then BitVec.ofNat 8 111 else
  if address.toNat == 16442174 then BitVec.ofNat 8 110 else
  if address.toNat == 16442175 then BitVec.ofNat 8 95 else
  if address.toNat == 16442176 then BitVec.ofNat 8 110 else
  if address.toNat == 16442177 then BitVec.ofNat 8 111 else
  if address.toNat == 16442178 then BitVec.ofNat 8 114 else
  if address.toNat == 16442179 then BitVec.ofNat 8 109 else
  if address.toNat == 16442180 then BitVec.ofNat 8 97 else
  if address.toNat == 16442181 then BitVec.ofNat 8 108 else
  if address.toNat == 16442182 then BitVec.ofNat 8 0 else
  if address.toNat == 16443392 then BitVec.ofNat 8 15 else
  if 16443393 ≤ address.toNat ∧ address.toNat ≤ 16443395 then BitVec.ofNat 8 0 else
  if address.toNat == 16443396 then BitVec.ofNat 8 255 else
  if address.toNat == 16443397 then BitVec.ofNat 8 63 else
  if 16443398 ≤ address.toNat ∧ address.toNat ≤ 16443400 then BitVec.ofNat 8 0 else
  if address.toNat == 16443401 then BitVec.ofNat 8 96 else
  if 16443402 ≤ address.toNat ∧ address.toNat ≤ 16443403 then BitVec.ofNat 8 0 else
  if address.toNat == 16443404 then BitVec.ofNat 8 255 else
  if address.toNat == 16443405 then BitVec.ofNat 8 127 else
  if 16443406 ≤ address.toNat ∧ address.toNat ≤ 16443407 then BitVec.ofNat 8 0 else
  if address.toNat == 16443408 then BitVec.ofNat 8 63 else
  if 16443409 ≤ address.toNat ∧ address.toNat ≤ 16443416 then BitVec.ofNat 8 0 else
  if address.toNat == 16443417 then BitVec.ofNat 8 1 else
  if 16443418 ≤ address.toNat ∧ address.toNat ≤ 16443423 then BitVec.ofNat 8 0 else
  if 16443424 ≤ address.toNat ∧ address.toNat ≤ 16443431 then BitVec.ofNat 8 255 else
  if address.toNat == 16443432 then BitVec.ofNat 8 15 else
  if 16443433 ≤ address.toNat ∧ address.toNat ≤ 16443435 then BitVec.ofNat 8 0 else
  if address.toNat == 16443436 then BitVec.ofNat 8 255 else
  if address.toNat == 16443437 then BitVec.ofNat 8 63 else
  if 16443438 ≤ address.toNat ∧ address.toNat ≤ 16443440 then BitVec.ofNat 8 0 else
  if address.toNat == 16443441 then BitVec.ofNat 8 96 else
  if 16443442 ≤ address.toNat ∧ address.toNat ≤ 16443443 then BitVec.ofNat 8 0 else
  if address.toNat == 16443444 then BitVec.ofNat 8 255 else
  if address.toNat == 16443445 then BitVec.ofNat 8 127 else
  if 16443446 ≤ address.toNat ∧ address.toNat ≤ 16443447 then BitVec.ofNat 8 0 else
  if address.toNat == 16443448 then BitVec.ofNat 8 52 else
  if 16443449 ≤ address.toNat ∧ address.toNat ≤ 16443463 then BitVec.ofNat 8 0 else
  if address.toNat == 16443464 then BitVec.ofNat 8 255 else
  if address.toNat == 16443465 then BitVec.ofNat 8 7 else
  if 16443466 ≤ address.toNat ∧ address.toNat ≤ 16443471 then BitVec.ofNat 8 0 else
  if address.toNat == 16443472 then BitVec.ofNat 8 15 else
  if 16443473 ≤ address.toNat ∧ address.toNat ≤ 16443475 then BitVec.ofNat 8 0 else
  if address.toNat == 16443476 then BitVec.ofNat 8 255 else
  if address.toNat == 16443477 then BitVec.ofNat 8 63 else
  if 16443478 ≤ address.toNat ∧ address.toNat ≤ 16443480 then BitVec.ofNat 8 0 else
  if address.toNat == 16443481 then BitVec.ofNat 8 96 else
  if 16443482 ≤ address.toNat ∧ address.toNat ≤ 16443483 then BitVec.ofNat 8 0 else
  if address.toNat == 16443484 then BitVec.ofNat 8 255 else
  if address.toNat == 16443485 then BitVec.ofNat 8 127 else
  if 16443486 ≤ address.toNat ∧ address.toNat ≤ 16443487 then BitVec.ofNat 8 0 else
  if address.toNat == 16443488 then BitVec.ofNat 8 23 else
  if 16443489 ≤ address.toNat ∧ address.toNat ≤ 16443503 then BitVec.ofNat 8 0 else
  if 16443504 ≤ address.toNat ∧ address.toNat ≤ 16443508 then BitVec.ofNat 8 255 else
  if 16443509 ≤ address.toNat ∧ address.toNat ≤ 16443511 then BitVec.ofNat 8 0 else
  0

/-- The existing host ABI entry, using the caller's prepared memory verbatim.
This preserves the complete guest CPU object, APIC backing, and guest RAM. -/
def sourceEntryWithMemory (input : Input) (memory : Mem 64 8) : Config Nat Host :=
  ⟨0xc388c0, env![0,
      repeat[3](0),
      BitVec.ofNat 64 stackTop,
      0,
      input,
      BitVec.ofNat 64 cpuBase,
      repeat[8](0),
      1,
      BitVec.ofNat 64 0xc388c0,
      repeat[72](0),
      memory]⟩
/-- Compatibility entry for the original x87-only binding. -/
def sourceEntry (input : Input) (state : Env Qemu) : Config Nat Host :=
  sourceEntryWithMemory input (initialMemory state)


/-- The x87 object view depends only on the backing memory. -/
def readX87Memory (memory : Mem 64 8) : Env Qemu :=
  env![readWord 8 memory (cpuBase+752),
      readWord 8 memory (cpuBase+768),
      readWord 8 memory (cpuBase+784),
      readWord 8 memory (cpuBase+800),
      readWord 8 memory (cpuBase+816),
      readWord 8 memory (cpuBase+832),
      readWord 8 memory (cpuBase+848),
      readWord 8 memory (cpuBase+864),
      readWord 2 memory (cpuBase+760),
      readWord 2 memory (cpuBase+776),
      readWord 2 memory (cpuBase+792),
      readWord 2 memory (cpuBase+808),
      readWord 2 memory (cpuBase+824),
      readWord 2 memory (cpuBase+840),
      readWord 2 memory (cpuBase+856),
      readWord 2 memory (cpuBase+872),
      readWord 4 memory (cpuBase+736),
      readWord 8 memory (cpuBase+744),
      readWord 2 memory (cpuBase+740),
      readWord 2 memory (cpuBase+742),
      readWord 2 memory (cpuBase+880),
      readWord 2 memory (cpuBase+882),
      readWord 2 memory (cpuBase+884),
      readWord 8 memory (cpuBase+888),
      readWord 8 memory (cpuBase+896),
      readWord 8 memory (cpuBase+904),
      readWord 8 memory (cpuBase+912),
      readWord 2 memory (cpuBase+920)]

def sourceRead (s : Config Nat Host) : Env Qemu :=
  readX87Memory (Env.lookup s.env (slot[90]))



end Fsoa.Fild
