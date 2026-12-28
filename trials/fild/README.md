# FILD state projection experiment

## Scope for this README

This README specifies the fixed-input helper projection experiment only. Its
boundary is not a project-wide restriction and does not override the active
`fsoa-fild-decoder` workspace goal: consider the FILD decoder steps when they
help advance reuse of the compiler mapping across function targets in the same
binary. In that workspace, model the smallest useful decoder step that fits
the actual compiler.

Define `Fsoa.Fild.Candidate.submission : Fsoa.Fild.Submission` in
`trials/fild/Candidate.lean`, importing `Fsoa/Fild/Projection.lean`. Supply actual AYXG guarded updates and their
`CorrectProjection` proof. The operand selects the target system externally;
every target state is exactly `Env GuestState.Target`: the agreed guest x86
registers/flags/SIMD/control state, full x87, and backed guest RAM. No host CPU
state, control locations, phase, scratch, or other mutable state may be added.
For this fixed-input helper trial, the guest instruction is already decoded and
the guest-memory operand is already loaded. Those steps are out of scope here;
the `fsoa-fild-decoder` workspace may consider them separately when they advance
its compiler-mapping goal. Guest RAM is retained in the state mapping.
The fixed external RAM binding is also a parameter; a program cannot depend on
the chosen initial host representative.

Reuse `Fsoa/Mapping.lean` and the proved mapping in `Fsoa/Fild/Mapping.lean`.
The source is the extracted AYXG system in `Fsoa/Fild/Source.lean`; its concrete
entry constructor is `Fsoa.Fild.sourceEntryWithMemory`. `GuestState.Relates`
composes the symbolic field mappings; `GuestState.relates_iff` proves it is
exactly the observation used by the transition contract. `GuestPreparation`
fixes initial conditions and separates harness coverage from your rewrite task.
Original extraction artifacts are held separately. See the repository README.

The generic obligation in `Fsoa/TransitionMapping.lean` preserves retained-state
changes in both directions. Steps with unchanged retained state may stutter.
It does not require intermediate states to equal a final result. It does not
require fewer control sites, smaller expressions, or a separate completion protocol. This is ordinary weak bisimulation,
without an additional divergence-equivalence requirement.

Do not change the fixed source, mapping, target state, or proof obligation.
Work in `trials/fild/Candidate.lean` and proof modules under
`trials/fild/Candidate/` only. No sorry, admit, or new
axioms. If the requested projection is impossible, report the precise obstruction;
do not weaken the task. Determining feasibility is part of this experiment.

Work locally; build remotely under a bounded child of fleet-build.slice.
Commit coherent checkpoints. Do not push, merge, or launch other agents.

Status: full guest-state coverage and preparation proofs pass. The main Astra
and both independent Astras approved the contract and final readability cleanup.
The exact code revision passed the complete checker; see `VALIDATION.md` for
commands, proof basis, and evidence limits. No new Luna trial has been launched.

Validation from the repository root on the remote snapshot:

```sh
nix develop --no-write-lock-file --command bash trials/fild/check.sh
```

This builds the source dependencies sequentially, compiles the `Candidate`
Lake library (including modules under `trials/fild/Candidate/`), and checks the
named `Fsoa.Fild.Candidate.submission`. It prints its transitive axiom dependencies
for review; successful compilation alone does not approve that dependency list.
The unimplemented starter must fail this check. To check just the fixed contract,
use `bash trials/fild/check.sh --contract-only` inside the same Nix shell.
