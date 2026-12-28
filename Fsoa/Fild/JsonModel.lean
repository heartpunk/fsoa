import Lean
import Ayxg.QfAbv.JsonCodec
import Fsoa.Fild.SourceHost
set_option maxRecDepth 10000

namespace Fsoa.Fild.JsonModel
open Lean Ayxg.QfAbv

structure FunctionModel where
  functionId : String
  entry : Nat
  regionPCs : List Nat
  exitPCs : List Nat
  edges : List SourceData.Edge

private inductive TargetKind where
  | address (pc : Nat)
  | symbolic
  | terminal

private structure ParsedEdge where
  edge : SourceData.Edge
  target : TargetKind

private def field := JsonCodec.field
private def natField := JsonCodec.natField

private def parseExprAs (sort : TermSort) (json : Json) :
    Except String (Expr SourceData.Host sort) := do
  JsonCodec.asSort sort (← JsonCodec.parseExpr SourceData.Host json)

private def parseUpdateAt : (output : Ctx) → List Json →
    Except String (StateUpdate SourceData.Host output)
  | [], [] => pure .nil
  | ⟨name, sort⟩ :: rest, assignment :: assignments => do
      let actual ← (← field assignment "name").getStr?
      if actual != name then throw s!"unexpected update field {actual}; expected {name}"
      let value ← parseExprAs sort (← field assignment "value")
      return .cons value (← parseUpdateAt rest assignments)
  | _, _ => throw "simultaneous_update does not match the FILD host context"

private def parseEdge (json : Json) : Except String ParsedEdge := do
  let pc ← natField json "source"
  let summary ← field json "summary"
  match summary.getObjVal? "external_effect" with
  | .ok _ => throw "external_effect is outside this FILD source-state adapter"
  | .error _ => pure ()
  let guard ← parseExprAs .bool (← field summary "guard")
  let assignments ← (← field summary "simultaneous_update").getArr?
  let update ← parseUpdateAt SourceData.Host assignments.toList
  let nextPC ← parseExprAs (.bv 64) (← field summary "mirrored_pc")
  let target := ← field summary "target"
  let targetKind ← (← field target "kind").getStr?
  let target ← match targetKind with
    | "address" => pure (.address (← natField target "value"))
    | "symbolic" => pure .symbolic
    | "halt" | "error" | "stuck" => pure .terminal
    | other => throw s!"unknown WRUH target kind {other}"
  return {
    edge := { pc := pc, label := ⟨guard, update⟩, nextPC := nextPC }
    target := target
  }

private def validateDeclarations : List Json → Ctx → Except String Unit
  | [], [] => pure ()
  | item :: items, expected :: rest => do
      let actual ← JsonCodec.parseDecl item
      if actual.name != expected.name then
        throw s!"WRUH declaration {actual.name} does not match {expected.name}"
      if (JsonCodec.sortJson actual.sort).compress !=
          (JsonCodec.sortJson expected.sort).compress then
        throw s!"WRUH declaration {actual.name} has the wrong sort"
      validateDeclarations items rest
  | _, _ => throw "WRUH declarations do not match the FILD host context"

private def isReturn (identity : String) : Bool :=
  identity == "ret" || identity.startsWith "ret "

private def returnSites : List Json → Except String (List Nat)
  | [] => pure []
  | occurrence :: rest => do
      let sites ← returnSites rest
      match field occurrence "origin" with
      | .error _ => pure sites
      | .ok origin =>
        match field origin "kind" with
        | .error _ => pure sites
        | .ok kindJson => do
          let kind ← kindJson.getStr?
          if kind != "decoded_instruction" then pure sites
          else do
            let identity ← (← field origin "instruction_identity").getStr?
            if isReturn identity then
              pure ((← natField origin "canonical_address") :: sites)
            else pure sites

private def exitSites (returnPC : Nat) (sources returns : List Nat)
    (edges : List ParsedEdge) : List Nat :=
  let exits := edges.foldl (fun sites parsed =>
    if parsed.edge.pc ∈ returns then returnPC :: sites
    else match parsed.target with
      | .address target => if target ∈ sources then sites else target :: sites
      | .symbolic => parsed.edge.pc :: sites
      | .terminal => parsed.edge.pc :: sites) []
  (if returns.isEmpty then exits else returnPC :: exits).eraseDups

def parseFunction (returnPC : Nat) (json : Json) :
    Except String FunctionModel := do
  if (← (← field json "schema").getStr?) != "ghot-fresh-function-v1" then
    throw "expected a ghot-fresh-function-v1 model"
  validateDeclarations (← (← field json "declarations").getArr?).toList SourceData.Host
  let functionId ← (← field json "function_id").getStr?
  let entry ← natField json "entry"
  let edges ← (← (← field json "local_edges").getArr?).toList.mapM parseEdge
  let returns ← returnSites (← (← field json "occurrences").getArr?).toList
  let sources := edges.map (·.edge.pc) |>.eraseDups
  let regionPCs := (entry :: sources).eraseDups
  let exits := exitSites returnPC sources returns edges
  return ⟨functionId, entry, regionPCs, exits, edges.map (·.edge)⟩

def parseFunctionText (returnPC : Nat) (text : String) :
    Except String FunctionModel := do
  parseFunction returnPC (← Json.parse text)

/-- Decode either one WRUH function or a whole `wruh-fresh-bundle-v1` binary.
Every function in a bundle is returned; there is no target selector. -/
def parseBinary (returnPC : Nat) (json : Json) : Except String (List FunctionModel) := do
  let schema ← (← field json "schema").getStr?
  let functions ← match schema with
    | "ghot-fresh-function-v1" => pure #[json]
    | "wruh-fresh-bundle-v1" => (← field json "functions").getArr?
    | other => throw s!"unsupported WRUH model schema {other}"
  if functions.isEmpty then throw "WRUH binary bundle contains no functions"
  functions.toList.mapM (parseFunction returnPC)

def parseBinaryText (returnPC : Nat) (text : String) :
    Except String (List FunctionModel) := do
  parseBinary returnPC (← Json.parse text)

end Fsoa.Fild.JsonModel
