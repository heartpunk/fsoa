module

public import Lean

@[expose] public section

open Lean

/-- Entries are named expressions or inclusive runs of `n`-numbered expressions.
This notation expands directly to the original `.cons`/`.nil` constructors. -/
declare_syntax_cat updateEntry
syntax ident : updateEntry
syntax "n[" num ":" num "]" : updateEntry
syntax "updates![" updateEntry,* "]" : term

macro_rules
  | `(updates![$entries:updateEntry,*]) => do
      let mut values : Array (TSyntax `term) := #[]
      for entry in entries.getElems do
        match entry with
        | `(updateEntry| $id:ident) => values := values.push ⟨id.raw⟩
        | `(updateEntry| n[$lo:num:$hi:num]) =>
            if lo.getNat > hi.getNat then
              Macro.throwErrorAt entry "descending update range"
            for i in [lo.getNat:hi.getNat + 1] do
              values := values.push ⟨Lean.mkIdentFrom lo (Lean.Name.mkSimple s!"n{i}")⟩
        | _ => Macro.throwUnsupported
      let mut result ← `(.nil)
      for value in values.reverse do
        result ← `(.cons $value $result)
      return result
