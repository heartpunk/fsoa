module

public import Fsoa.Fild.SymbolicBinding

@[expose] public section

namespace Fsoa.Fild.SymbolicProjection
open Ayxg.QfAbv
set_option maxRecDepth 10000

/-- Copy a bank whose source and target have the same sequence of sorts. -/
local macro "copyView![" count:num "]" : term => do
  let mut result ← `(fun v => nomatch v)
  for i in (List.range count.getNat).reverse do
    let index := Lean.Syntax.mkNumLit (toString i)
    result ← `(fun v => by
      cases v with
      | here => exact .var (slot[$index])
      | there v => exact ($result) v)
  return result

local macro "typedView![" xs:term,* "]" : term => do
  let mut result ← `(fun v => nomatch v)
  for expression in xs.getElems.reverse do
    result ← `(fun v => by
      cases v with
      | here => exact $expression
      | there v => exact ($result) v)
  return result

def registers : SymbolicView GuestRegisters.Source GuestRegisters.Target := copyView![17]
def direct : SymbolicView GuestDirect.Source GuestDirect.Target := copyView![52]

def control : SymbolicView GuestControl.Source GuestControl.Target :=
  view![GuestControl.direction (tail := []), GuestControl.alignmentCheck (tail := []),
    GuestControl.identification (tail := []), GuestControl.rounding (tail := [])]

def flags : SymbolicView GuestFlags.Source GuestFlags.Target :=
  view![GuestFlags.flagBit 0 (by decide), GuestFlags.flagBit 6 (by decide),
    GuestFlags.flagBit 7 (by decide), GuestFlags.flagBit 11 (by decide),
    GuestFlags.flagBit 2 (by decide), GuestFlags.flagBit 4 (by decide)]

def cr8 : SymbolicView GuestCr8.Source GuestCr8.Target := view![GuestCr8.decoded (tail := [])]

def x87 : SymbolicView Qemu X87 :=
  typedView![.concat 16 64 (.var (slot[8])) (.var (slot[0])),
    .concat 16 64 (.var (slot[9])) (.var (slot[1])),
    .concat 16 64 (.var (slot[10])) (.var (slot[2])),
    .concat 16 64 (.var (slot[11])) (.var (slot[3])),
    .concat 16 64 (.var (slot[12])) (.var (slot[4])),
    .concat 16 64 (.var (slot[13])) (.var (slot[5])),
    .concat 16 64 (.var (slot[14])) (.var (slot[6])),
    .concat 16 64 (.var (slot[15])) (.var (slot[7])),
    .var (slot[16]), .var (slot[17]), .var (slot[18]), .var (slot[19]),
    .var (slot[20]), .var (slot[21]), .var (slot[22]), .var (slot[23]), .var (slot[24])]

variable [FPInterpretation]

theorem registers_eval (source : Env GuestRegisters.Source) :
    Subst.eval registers source = GuestRegisters.project source := by
  rfl

theorem direct_eval (source : Env GuestDirect.Source) :
    Subst.eval direct source = GuestDirect.project source := by
  rfl

theorem x87_eval (source : Env Qemu) :
    Subst.eval x87 source = Fild.project source := by
  rfl

theorem control_eval (source : Env GuestControl.Source) :
    Subst.eval control source = GuestControl.project source := by
  simp [control, SymbolicView.cons, Subst.eval, GuestControl.project]

theorem flags_eval (source : Env GuestFlags.Source) :
    Subst.eval flags source = GuestFlags.project source := by
  simp [flags, SymbolicView.cons, Subst.eval, GuestFlags.project]

theorem cr8_eval (source : Env GuestCr8.Source) :
    Subst.eval cr8 source = GuestCr8.project source := by
  simp [cr8, SymbolicView.cons, Subst.eval, GuestCr8.project]

end Fsoa.Fild.SymbolicProjection
