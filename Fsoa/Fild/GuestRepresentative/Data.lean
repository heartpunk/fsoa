module

public import Fsoa.Slot
public import Fsoa.Fild.GuestPreparation
public import Fsoa.Fild.GuestRepresentative.WordOverlay

@[expose] public section

namespace Fsoa.Fild.GuestRepresentative
open Ayxg.QfAbv Ayxg.LTS.QfAbv
set_option maxRecDepth 10000
set_option maxHeartbeats 10000000
variable [FPInterpretation]

def cpuImage (gpr : Env GuestRegisters.Target) (direct : Env GuestDirect.Target)
    (control : Env GuestControl.Target) (flags : Env GuestFlags.Target)
    (cr8 : Env GuestCr8.Target) (x87 : Env X87) : Mem 64 8 :=
  wordOverlay (cpuBase + 0) 8 (((Env.lookup gpr .here))) (
  wordOverlay (cpuBase + 8) 8 (((Env.lookup gpr (slot[1])))) (
  wordOverlay (cpuBase + 16) 8 (((Env.lookup gpr (slot[2])))) (
  wordOverlay (cpuBase + 24) 8 (((Env.lookup gpr (slot[3])))) (
  wordOverlay (cpuBase + 32) 8 (((Env.lookup gpr (slot[4])))) (
  wordOverlay (cpuBase + 40) 8 (((Env.lookup gpr (slot[5])))) (
  wordOverlay (cpuBase + 48) 8 (((Env.lookup gpr (slot[6])))) (
  wordOverlay (cpuBase + 56) 8 (((Env.lookup gpr (slot[7])))) (
  wordOverlay (cpuBase + 64) 8 (((Env.lookup gpr (slot[8])))) (
  wordOverlay (cpuBase + 72) 8 (((Env.lookup gpr (slot[9])))) (
  wordOverlay (cpuBase + 80) 8 (((Env.lookup gpr (slot[10])))) (
  wordOverlay (cpuBase + 88) 8 (((Env.lookup gpr (slot[11])))) (
  wordOverlay (cpuBase + 96) 8 (((Env.lookup gpr (slot[12])))) (
  wordOverlay (cpuBase + 104) 8 (((Env.lookup gpr (slot[13])))) (
  wordOverlay (cpuBase + 112) 8 (((Env.lookup gpr (slot[14])))) (
  wordOverlay (cpuBase + 120) 8 (((Env.lookup gpr (slot[15])))) (
  wordOverlay (cpuBase + 256) 8 (((Env.lookup gpr (slot[16])))) (
  wordOverlay (cpuBase + 960) 64 (((Env.lookup direct .here))) (
  wordOverlay (cpuBase + 1024) 64 (((Env.lookup direct (slot[1])))) (
  wordOverlay (cpuBase + 1088) 64 (((Env.lookup direct (slot[2])))) (
  wordOverlay (cpuBase + 1152) 64 (((Env.lookup direct (slot[3])))) (
  wordOverlay (cpuBase + 1216) 64 (((Env.lookup direct (slot[4])))) (
  wordOverlay (cpuBase + 1280) 64 (((Env.lookup direct (slot[5])))) (
  wordOverlay (cpuBase + 1344) 64 (((Env.lookup direct (slot[6])))) (
  wordOverlay (cpuBase + 1408) 64 (((Env.lookup direct (slot[7])))) (
  wordOverlay (cpuBase + 1472) 64 (((Env.lookup direct (slot[8])))) (
  wordOverlay (cpuBase + 1536) 64 (((Env.lookup direct (slot[9])))) (
  wordOverlay (cpuBase + 1600) 64 (((Env.lookup direct (slot[10])))) (
  wordOverlay (cpuBase + 1664) 64 (((Env.lookup direct (slot[11])))) (
  wordOverlay (cpuBase + 1728) 64 (((Env.lookup direct (slot[12])))) (
  wordOverlay (cpuBase + 1792) 64 (((Env.lookup direct (slot[13])))) (
  wordOverlay (cpuBase + 1856) 64 (((Env.lookup direct (slot[14])))) (
  wordOverlay (cpuBase + 1920) 64 (((Env.lookup direct (slot[15])))) (
  wordOverlay (cpuBase + 1984) 64 (((Env.lookup direct (slot[16])))) (
  wordOverlay (cpuBase + 2048) 64 (((Env.lookup direct (slot[17])))) (
  wordOverlay (cpuBase + 2112) 64 (((Env.lookup direct (slot[18])))) (
  wordOverlay (cpuBase + 2176) 64 (((Env.lookup direct (slot[19])))) (
  wordOverlay (cpuBase + 2240) 64 (((Env.lookup direct (slot[20])))) (
  wordOverlay (cpuBase + 2304) 64 (((Env.lookup direct (slot[21])))) (
  wordOverlay (cpuBase + 2368) 64 (((Env.lookup direct (slot[22])))) (
  wordOverlay (cpuBase + 2432) 64 (((Env.lookup direct (slot[23])))) (
  wordOverlay (cpuBase + 2496) 64 (((Env.lookup direct (slot[24])))) (
  wordOverlay (cpuBase + 2560) 64 (((Env.lookup direct (slot[25])))) (
  wordOverlay (cpuBase + 2624) 64 (((Env.lookup direct (slot[26])))) (
  wordOverlay (cpuBase + 2688) 64 (((Env.lookup direct (slot[27])))) (
  wordOverlay (cpuBase + 2752) 64 (((Env.lookup direct (slot[28])))) (
  wordOverlay (cpuBase + 2816) 64 (((Env.lookup direct (slot[29])))) (
  wordOverlay (cpuBase + 2880) 64 (((Env.lookup direct (slot[30])))) (
  wordOverlay (cpuBase + 2944) 64 (((Env.lookup direct (slot[31])))) (
  wordOverlay (cpuBase + 3080) 8 (((Env.lookup direct (slot[32])))) (
  wordOverlay (cpuBase + 3088) 8 (((Env.lookup direct (slot[33])))) (
  wordOverlay (cpuBase + 3096) 8 (((Env.lookup direct (slot[34])))) (
  wordOverlay (cpuBase + 3104) 8 (((Env.lookup direct (slot[35])))) (
  wordOverlay (cpuBase + 3112) 8 (((Env.lookup direct (slot[36])))) (
  wordOverlay (cpuBase + 3120) 8 (((Env.lookup direct (slot[37])))) (
  wordOverlay (cpuBase + 3128) 8 (((Env.lookup direct (slot[38])))) (
  wordOverlay (cpuBase + 3136) 8 (((Env.lookup direct (slot[39])))) (
  wordOverlay (cpuBase + 312) 2 (((Env.lookup direct (slot[40])))) (
  wordOverlay (cpuBase + 336) 2 (((Env.lookup direct (slot[41])))) (
  wordOverlay (cpuBase + 360) 2 (((Env.lookup direct (slot[42])))) (
  wordOverlay (cpuBase + 384) 2 (((Env.lookup direct (slot[43])))) (
  wordOverlay (cpuBase + 408) 2 (((Env.lookup direct (slot[44])))) (
  wordOverlay (cpuBase + 432) 2 (((Env.lookup direct (slot[45])))) (
  wordOverlay (cpuBase + 416) 8 (((Env.lookup direct (slot[46])))) (
  wordOverlay (cpuBase + 440) 8 (((Env.lookup direct (slot[47])))) (
  wordOverlay (cpuBase + 552) 8 (((Env.lookup direct (slot[48])))) (
  wordOverlay (cpuBase + 568) 8 (((Env.lookup direct (slot[49])))) (
  wordOverlay (cpuBase + 576) 8 (((Env.lookup direct (slot[50])))) (
  wordOverlay (cpuBase + 584) 8 (((Env.lookup direct (slot[51])))) (
  wordOverlay (cpuBase + 264) 8 ((((Env.lookup control (slot[1])) <<< 18 |||
      (Env.lookup control (slot[2])) <<< 21))) (
  wordOverlay (cpuBase + 272) 8 (((0 : BitVec 64))) (
  wordOverlay (cpuBase + 280) 8 (((((Env.lookup flags .here).zeroExtend 64 <<< 0) |||
      ((Env.lookup flags (slot[1])).zeroExtend 64 <<< 6) |||
      ((Env.lookup flags (slot[2])).zeroExtend 64 <<< 7) |||
      ((Env.lookup flags (slot[3])).zeroExtend 64 <<< 11) |||
      ((Env.lookup flags (slot[4])).zeroExtend 64 <<< 2) |||
      ((Env.lookup flags (slot[5])).zeroExtend 64 <<< 4)))) (
  wordOverlay (cpuBase + 288) 8 (((0 : BitVec 64))) (
  wordOverlay (cpuBase + 296) 4 (((0 : BitVec 32))) (
  wordOverlay (cpuBase + 300) 4 (((Env.lookup control .here).extractLsb' 0 32)) (
  wordOverlay (cpuBase + 308) 4 (((8 : BitVec 32))) (
  wordOverlay (cpuBase + 944) 4 ((((Env.lookup control (slot[3])).extractLsb' 0 32 <<< 13))) (
  wordOverlay (cpuBase + 13616) 4 (((Env.lookup cr8 .here).extractLsb' 0 32)) (
  initialMemory (representative x87)))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

def controlSource (control : Env GuestControl.Target) : Env GuestControl.Source :=
  (env![((Env.lookup control (slot[1])) <<< 18 ||| (Env.lookup control (slot[2])) <<< 21),
      (Env.lookup control .here).extractLsb' 0 32,
      ((Env.lookup control (slot[3])).extractLsb' 0 32 <<< 13)])

def flagsSource (control : Env GuestControl.Target) (flags : Env GuestFlags.Target) :
    Env GuestFlags.Source :=
  (env![((Env.lookup control (slot[1])) <<< 18 ||| (Env.lookup control (slot[2])) <<< 21),
      0,
      ((Env.lookup flags .here).zeroExtend 64 <<< 0) |||
      ((Env.lookup flags (slot[1])).zeroExtend 64 <<< 6) |||
      ((Env.lookup flags (slot[2])).zeroExtend 64 <<< 7) |||
      ((Env.lookup flags (slot[3])).zeroExtend 64 <<< 11) |||
      ((Env.lookup flags (slot[4])).zeroExtend 64 <<< 2) |||
      ((Env.lookup flags (slot[5])).zeroExtend 64 <<< 4),
      0,
      0])

def cr8Source (cr8 : Env GuestCr8.Target) : Env GuestCr8.Source :=
  env![8,
      (Env.lookup cr8 .here).extractLsb' 0 32,
      false,
      false,
      0,
      0]

def memory (ram : GuestPreparation.RAM) (target : Env GuestState.Target) : Mem 64 8 :=
  let (gpr, rest) := splitEnv GuestRegisters.Target target
  let (direct, rest) := splitEnv GuestDirect.Target rest
  let (control, rest) := splitEnv GuestControl.Target rest
  let (flags, rest) := splitEnv GuestFlags.Target rest
  let (cr8, rest) := splitEnv GuestCr8.Target rest
  let (x87, guestMemory) := splitEnv X87 rest
  ram.installRAM (Env.lookup guestMemory .here)
    (cpuImage gpr direct control flags cr8 x87)

end Fsoa.Fild.GuestRepresentative
