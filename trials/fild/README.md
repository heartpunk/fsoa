# FILD state projection experiment

## Scope

This trial starts after instruction decoding and operand loading. The
separate decoder workspace is unnecessary for this trial.

Define `Fsoa.Fild.Candidate.submission : Fsoa.Fild.Submission` in
[Candidate.lean](Candidate.lean). Import the
[projection contract](../../Fsoa/Fild/Projection.lean) and supply AYXG
guarded updates with a `CorrectProjection` proof. The operand selects the
target system externally. Each target state has type `Env GuestState.Target`
and contains the agreed guest x86 registers, flags, SIMD and control state,
full x87 state and backed guest RAM. Do not add host CPU state, control
locations, phase, scratch or other mutable state. The program takes the
fixed RAM binding as a parameter and must work for every prepared host
representative.

Reuse `Fsoa/Mapping.lean` and the proved mapping in `Fsoa/Fild/Mapping.lean`.
The source is the extracted AYXG system in `Fsoa/Fild/Source.lean`; its concrete
entry constructor is `Fsoa.Fild.sourceEntryWithMemory`. `GuestState.Relates`
composes the symbolic field mappings; `GuestState.relates_iff` proves it is
exactly the observation used by the transition contract. `GuestPreparation`
fixes initial conditions and separates harness coverage from your rewrite task.
Original extraction artifacts are held separately. See the repository README.

[The transition contract](../../Fsoa/TransitionMapping.lean) requires
**divergence-sensitive weak bisimulation**. Both systems must match changes in
retained state. A finite sequence of silent steps may stutter. Related states
must agree on whether an infinite silent execution exists, so a silent loop
cannot match a halt. See `WeakBisimulation.divergence` and
`WeakBisimulation.noLostLoop`. The contract does not require fewer control
sites, smaller expressions, or a separate completion protocol.

Do not change the fixed source, mapping, target state, or proof obligation.
Work in `trials/fild/Candidate.lean` and proof modules under
`trials/fild/Candidate/` only. Do not use `sorry`, `admit` or new axioms.
If the projection is impossible, describe the precise obstruction and keep
the contract intact.

## Checking the contract and a candidate

The [validation record](VALIDATION.md) documents a historical contract-only
pass and a negative check of the empty starter. Its six-helper comparison
covered 706 edges. The [current source](../../Fsoa/Fild/Source.lean) assembles
eight helpers with 754 edges. That run does not validate this snapshot.

The [root AYXG pin](../../README.md#known-gaps) lacks a required module.
Once a compatible pin is available, run the fixed contract check from the
repository root.

```sh
nix develop --no-write-lock-file --command bash trials/fild/check.sh --contract-only
```

This builds the source models sequentially and checks `coverage` and
`entry_bijection`, including their axiom reports. To test a submission, omit
`--contract-only`. The full check also builds the `Candidate` library and
requires `Fsoa.Fild.Candidate.submission`. The shipped starter has no such
definition, so it cannot pass. Review the printed axiom dependencies of any
completed submission.
