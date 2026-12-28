import Fsoa.Fild.Source000000000039cae0
import Fsoa.Fild.Source00000000003a6340
import Fsoa.Fild.Source00000000003a8ee0
import Fsoa.Fild.Source00000000003afd30
import Fsoa.Fild.Source00000000003c0600
import Fsoa.Fild.Source00000000003c0690
import Fsoa.Fild.Source0000000000838810
import Fsoa.Fild.Source00000000008388c0
namespace Fsoa.Fild.SourceData
open Ayxg.QfAbv Ayxg.LTS.QfAbv
variable [FPInterpretation]
def edges : List Edge :=
  Source000000000039cae0.edges ++
  Source00000000003a6340.edges ++
  Source00000000003a8ee0.edges ++
  Source00000000003afd30.edges ++
  Source00000000003c0600.edges ++
  Source00000000003c0690.edges ++
  Source0000000000838810.edges ++
  Source00000000008388c0.edges
def source : SymbolicTransitionSystem Nat Host Edge where
  edgeSemantics := { source := Edge.pc, symbolicLabel := Edge.label, nextControl := fun e s => (Eval.evalBv s.env e.nextPC).toNat }
  transAt := fun pc => Ayxg.Enumeration.ofList (edges.filter (fun e => e.pc == pc))
theorem sourceWellFormed : source.WellFormed := by
  intro pc e h
  have := (List.mem_filter.mp (Ayxg.Enumeration.mem_ofList.mp h)).2
  exact of_decide_eq_true this
end Fsoa.Fild.SourceData
