import Prepared
import Ayxg.QfAbv.JsonCodec
import Ayxg.QfAbv.ExecutableFP
open Ayxg.QfAbv Ayxg.LTS.QfAbv Futamura.Reference Fsoa.Fild.Utem
open Lean Ayxg.QfAbv.JsonCodec
set_option maxRecDepth 10000
local instance : FPInterpretation := FPInterpretation.executableChoice

def updateRoots : StateUpdate Γ Δ → List (TypedExpr Γ)
  | .nil => []
  | .cons rhs rest => .mk _ rhs :: updateRoots rest

def labelDag (label : SymbolicLabel Γ) : Json :=
  writeRootsDag (.mk .bool label.guard :: updateRoots label.update)

def declarations (ctx : Ctx) : Json := toJson (ctx.map fun d =>
  Json.mkObj [("name", toJson d.name), ("sort", sortJson d.sort)])

def factJson (fact : Futamura.Reference.Fact Γ) : Json :=
  writeRootsDag [⟨fact.sort, fact.cell.expr⟩, ⟨fact.sort, fact.value.expr⟩]

def contextJson (table : ContextTable Γ budget) : Json :=
  toJson ((List.finRange (budget + 2)).map fun i =>
    Json.mkObj [("index", toJson i.val), ("facts", toJson ((table.get i).map factJson))])

def main (args : List String) : IO Unit := do
  let budget := (args.headD "0").toNat!
  let profile := (args[2]?).getD "abi"
  if profile != "abi" && profile != "prepared" then
    throw (IO.userError "profile must be abi or prepared")
  let cells := if profile == "prepared" then trackedPrepared else tracked
  let initializer := if profile == "prepared" then preparedEntry else entry
  let loadStart ← IO.monoMsNow
  let source := system
  IO.println s!"source_edges={Fsoa.Fild.SourceData.edges.length} budget={budget} profile={profile}"
  let start ← IO.monoMsNow
  IO.println s!"source_load_ms={start - loadStart}"
  let table := buildContexts budget cells source initializer
  let facts := (List.finRange (budget + 2)).map fun i => (table.get i).length
  -- Print the facts before sampling time: forcing only the table closure is
  -- insufficient, because its facts are demanded through `get`.
  IO.println s!"context_fact_counts={facts}"
  let contextDone ← IO.monoMsNow
  IO.println s!"context_ms={contextDone - start}"
  let residual := (emitEdges cells table source).toList
  let count := residual.length
  IO.println s!"residual_edges={count}"
  let emissionDone ← IO.monoMsNow
  IO.println s!"emission_ms={emissionDone - contextDone} specialization_ms={emissionDone - start}"
  for current in List.finRange (budget + 2) do
    let edges := residual.filter fun e => e.sourceContext = current
    IO.println s!"context={current.val} edges={edges.length} fallback_targets={(edges.filter fun e => e.targetContext.val = 0).length}"
  if let some path := args[1]? then
    let file ← IO.FS.Handle.mk (System.FilePath.mk path) .write
    file.putStrLn (Json.mkObj [
      ("kind", toJson "metadata"), ("schema", toJson "fild-utem-residual-v1"),
      -- The loaded modules may differ from a pinned revision or checkout HEAD.
      ("utem_commit", toJson "unknown"),
      ("fsoa_commit", toJson "unknown"),
      ("profile", toJson profile), ("budget", toJson budget), ("state", declarations (ResidualCtx budget Fsoa.Fild.SourceData.Host)),
      ("source_state", declarations Fsoa.Fild.SourceData.Host),
      ("input", declarations Remaining),
      ("contexts", contextJson table),
      ("entry", writeRootsDag (updateRoots (taggedEntry budget initializer))),
      ("root_order", toJson "guard, then simultaneous updates in declaration order")]).compress
    for edge in residual do
      file.putStrLn (Json.mkObj [
        ("kind", toJson "edge"), ("origin_pc", toJson edge.origin.pc),
        ("source_context", toJson edge.sourceContext.val),
        ("target_context", toJson edge.targetContext.val),
        ("origin_payload", labelDag edge.origin.label),
        ("payload", labelDag edge.label)]).compress
    IO.println s!"export={path}"
  IO.println s!"total_ms={(← IO.monoMsNow) - loadStart}"
