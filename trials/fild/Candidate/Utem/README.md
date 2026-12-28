# UTEM specialization of the FILD model

The shared compiler correctness integration is recorded in
[CORRECTNESS-INTEGRATION.md](CORRECTNESS-INTEGRATION.md). Current compiler work
uses `Fsoa.Compiler.Problem.Correct`; the November 15 results below remain
historical evidence for their original dependency revisions.

This is an isolated intermediate experiment. UTEM specializes the source model;
FSOA remains responsible for state erasure. The current guest-program checker
uses canonical `Fsoa.Fild.OperandCorrect`, which applies the shared
`Fsoa.Compiler.Problem.Correct`. This experiment supplies no completed guest-only
submission.

## Inputs and representation

- FSOA source baseline: `99da65855170f946ac7d136e6d8b3b727d7df4c7`.
- Authoritative UTEM: `heartpunk/utem` at
  `330bd77b22551827454c900862dab3b3501fb06a`.
- The recorded experiment used AYXG `324752afe80b05d7fd8854834725cf5ee360f173`.
  Current package configuration follows canonical FSOA's
  `7f93f63bc1975988c4009808134c2f3dd20d3313`; Lean validation against this new
  dependency revision is outstanding.
- The complete supplied six-helper source has 706 edges. No additional QEMU
  helpers have been added.
- `FildUtem.system` represents original control using the existing host RIP.
  `SourceBridge.source_step_exact` is the checked bridge to the source.
- `FildUtem.entry` keeps both operand and complete memory symbolic.
- `Prepared.preparedEntry` binds only `GuestPreparation.staticBytes`; its
  entry equation covers every memory satisfying the original `Prepared` predicate.
- UTEM adds its context tag and retains all 91 original fields. Observations
  erase that tag and use the supplied full guest-state mapping, including RAM.

The context budget limits specialization precision, not semantic coverage.
UTEM's empty-facts fallback retains all source edges, so a larger residual is
expected even if specialized contexts prune many edges. This is not state erasure,
transition compression, or a proof that FSOA completes compilation.

## Reproduce

The original runs used 8 GiB, zero swap and two CPUs.

From the repository root:

```sh
nix develop --no-write-lock-file --command bash -c \
  'cd trials/fild/Candidate/Utem && bash check.sh'
```

On first setup, run `lake update` from this experiment directory in the same
shell. Use private dependency checkouts; do not copy dependency symlinks from
another workspace. The experiment uses its own Lake package so it does not
alter the original FSOA dependency or submission setup.

After the checks pass, run in that directory and shell:

```sh
lake env lean --run Benchmark.lean 0 residual-abi-0.jsonl abi
lake env lean --run Benchmark.lean 1 residual-abi-1.jsonl abi
lake env lean --run Benchmark.lean 0 residual-prepared-0.jsonl prepared
```

The JSONL export includes typed state/input declarations, the closed initializer,
and each complete symbolic guard/update DAG with its original PC and source /
target context IDs. Updates are simultaneous. The in-memory Lean residual is the
proof-bearing artifact; the JSON writer's runtime identity cache is existing
AYXG infrastructure and does not constitute a proved serialization roundtrip.

## Validation status

The specialization library and source bridge passed checking; three complete
residual exports and their measurements are preserved. See [REPORT.md](REPORT.md)
for exact proof scope, measurements, evidence, and the stopping status.

`LiftMapping.lean` is an unchecked draft excluded from the library roots. Actual
FSOA compiler integration/evaluation is unfinished. Work is paused for tomorrow.
