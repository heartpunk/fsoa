import Fsoa.Fild.Source
import Ayxg.QfAbv.JsonCodec
import Lean
open Ayxg.QfAbv Fsoa.Fild.SourceData
private def updateRoots : {Δ : Ctx} → StateUpdate Host Δ → List (TypedExpr Host)
  | [], .nil => []
  | d :: _, .cons value rest => .mk d.sort value :: updateRoots rest
private def roots (edge : Edge) : List (TypedExpr Host) :=
  [.mk .bool edge.label.guard, .mk (.bv 64) edge.nextPC] ++ updateRoots edge.label.update
def main : IO Unit := do
  IO.println (JsonCodec.writeRootsDag (edges.flatMap roots)).compress
