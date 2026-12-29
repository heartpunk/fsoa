# UTEM specialization of the FILD model

This experiment specializes the source model. FSOA remains responsible for
state erasure. The [fixed-input trial](../../README.md) requires a
`Fsoa.Fild.Submission` proving `Fsoa.Fild.CorrectProjection`. The compiler
defines its own `Fsoa.Compiler.Correct` in
[Compiler.lean](../../../../Fsoa/Compiler.lean). This experiment supplies no
completed guest-only submission.

[CORRECTNESS-INTEGRATION.md](CORRECTNESS-INTEGRATION.md) describes a different
historical checkout. Its archive reference, checker names and dependency
alignment belong to that checkout.

## Inputs and representation

- The [current source](../../../../Fsoa/Fild/Source.lean) combines eight helpers
  and 754 edges. The November 15 measurements used six helpers and 706 edges.
- This package pins `heartpunk/utem` at
  `330bd77b22551827454c900862dab3b3501fb06a`.
- The [nested Lake package](lakefile.lean) pins AYXG at `7f93f63`. The
  [root Lake package](../../../../lakefile.lean) and the historical
  measurements use `324752a`. Compatibility with the current Lean 4.36.0
  setup is unverified. See the [root notes](../../../../README.md#known-gaps).
- In the `Fsoa.Fild.Utem` namespace, `system` represents control using the
  existing host RIP. `source_step_exact` in [SourceBridge.lean](SourceBridge.lean)
  relates its steps to the original model.
- `entry` keeps both operand and complete memory symbolic. `preparedEntry`
  binds only `GuestPreparation.staticBytes`. Its entry equation covers
  every memory satisfying the original `Prepared` predicate.
- UTEM adds its context tag and retains all 91 original fields. Observations
  erase that tag and use the supplied full guest-state mapping, including RAM.

The context budget limits specialization precision. UTEM's empty-facts
fallback retains all source edges, so specialization can increase the
residual size. It does not establish state erasure or compiler completion.

## Example commands

The historical runs used 8 GiB, zero swap and two CPUs. To check this
experiment with its own Lake configuration, run the following from the
repository root with access to its dependencies.

```sh
nix develop --no-write-lock-file --command bash -c \
  'cd trials/fild/Candidate/Utem && bash check.sh'
```

If the checks pass, run these small examples from this experiment directory
in the same Nix environment. The [report](REPORT.md) used ABI budgets 0 and
32 and prepared budget 32. These examples exercise the driver with different
inputs and do not reproduce the reported measurements.

```sh
lake env lean --run Benchmark.lean 0 residual-abi-0.jsonl abi
lake env lean --run Benchmark.lean 1 residual-abi-1.jsonl abi
lake env lean --run Benchmark.lean 0 residual-prepared-0.jsonl prepared
```

The JSONL export includes typed state and input declarations, the closed
initializer, and each symbolic guard and simultaneous update with its original
PC and context IDs. The driver cannot verify the loaded FSOA and UTEM
revisions. New exports use `"unknown"` for both `fsoa_commit` and
`utem_commit`. Record the exact source and dependency revisions separately
when collecting evidence. The Lean residual carries the proof. The JSON
serialization has no proved roundtrip.

## Validation status

[REPORT.md](REPORT.md) records the historical specialization and source bridge
checks. The [evidence directory](evidence/) contains the original driver,
artifact hashes and metrics. Raw residuals and execution logs are omitted.

`LiftMapping.lean` is an unchecked draft outside the nested library roots.
Compiler integration and evaluation remain unfinished.
