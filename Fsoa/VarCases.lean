module

public import Lean

@[expose] public section

/-- Exhaust a typed variable using one explicit proof per context slot.
This expands to nested `here`/`there` cases, without tactic search. -/
macro "var_cases " v:ident " using " "[" proofs:term,* "]" : tactic => do
  let mut result ← `(tactic| nomatch $v)
  for proof in proofs.getElems.reverse do
    let tail ← `(tacticSeq| $result:tactic)
    result ← `(tactic| cases $v:term with
      | here => exact $proof
      | there $v => $tail)
  return result
