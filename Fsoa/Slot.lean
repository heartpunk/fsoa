module

public import Lean

@[expose] public section

/-- A compact spelling of a typed de Bruijn variable. Expansion is exactly
`n` occurrences of `.there` followed by `.here`; the surrounding AYXG type
checks the index and sort just as it checks the explicit constructor chain. -/
macro "slot[" n:num "]" : term => do
  let mut result ← `(.here)
  for _ in List.range n.getNat do
    result ← `(.there $result)
  return result

/-- Constructor notation for a heterogeneous environment, also usable in patterns.
`repeat[n](value)` inside this notation repeats the constructor argument, so each
copy is checked against its own slot type. Neither notation adds runtime work. -/
syntax "repeat[" num "](" term ")" : term
macro "env![" xs:term,* "]" : term => do
  let mut result ← `(.nil)
  for x in xs.getElems.reverse do
    match x with
    | `(repeat[$n:num]($value)) =>
      for _ in List.range n.getNat do
        result ← `(.cons $value $result)
    | _ => result ← `(.cons $x $result)
  return result
