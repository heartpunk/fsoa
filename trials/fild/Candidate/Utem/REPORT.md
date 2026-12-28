# FILD specialization checkpoint — November 15, 2026

Stopped at the user's request for continuation tomorrow. UTEM successfully
specialized the supplied FILD model. This is specialization only; FSOA remains
responsible for state erasure. Actual FSOA compiler improvement has not yet been
measured.

## What works

The isolated experiment uses authoritative `heartpunk/utem` at
`330bd77b22551827454c900862dab3b3501fb06a`, with FSOA's existing AYXG pin
`324752afe80b05d7fd8854834725cf5ee360f173`. It covers all 706 extracted edges
across the six supplied helper functions, without adding other QEMU portions.
The original FSOA files, guest-only submission contract, and supplied mappings
were not changed.[^core]

The residual is an AYXG symbolic transition system with all 91 original fields
and UTEM's context tag. The operand and guest memory remain symbolic. The ABI
profile tracks all scalar host fields; 89 are initially known, while the operand
is dynamic. The prepared profile additionally binds and tracks the existing 269
fixture bytes. Its initializer is proved equal to the supplied initializer for
every memory satisfying the original `Prepared` predicate.[^core]

Completed exports contain the typed initializer, complete symbolic guards and
simultaneous updates, context facts, and original edge payloads. They are saved
as compressed JSONL with content hashes. Fallback context 0 retains all 706
source edges; specialized contexts supplement that coverage.[^results]

## Measurements

All runs used the test host, an 8 GiB memory limit, zero swap, and a two-CPU quota under
`fleet-build.slice`. Execution used `lake env lean --run Benchmark.lean`, not a
separately optimized native benchmark executable. These are single attempts,
not repeated statistical measurements. Dependency build time is excluded.

| Profile | Extra-context budget | Residual edges | Specialized edges | Benchmark total, including export | Entire unit wall time |
| --- | ---: | ---: | ---: | ---: | ---: |
| ABI | 0 | 707 | 1 | 4.311 s | 7.464 s |
| ABI | 32 | 740 | 34 | 29.099 s | 32.195 s |
| Prepared | 32 | 740 | 34 | 135.706 s | 138.267 s |

The budget excludes the reserved fallback and entry contexts. Exact recorded
peak memory was 496,533,504 bytes for ABI/32 and 533,458,944 bytes for Prepared/32.
ABI/0's journal reports a rounded 474.7M peak. The recorded memory-event counters
for both budget-32 attempts show no OOM or OOM kill.[^results]

The original driver's context/emission subphase timers sampled before some
values were forced. **Those subphase values are not used here.** The total timer
runs through completed export and is the metric above. The exact initial driver
is retained as `evidence/Benchmark.initial.lean.txt`. The current driver moves
phase timestamps after the values are printed/forced and preserves the same
whole-benchmark timing boundary; the pending budget-128 attempt uses that
correction.[^results]

For the 34 specialized edges at budget 32:

| Paired per-edge measurement | Original payloads | Specialized payloads |
| --- | ---: | ---: |
| Sum of distinct DAG nodes per edge | 3,906 | 1,097 |
| Stores with dynamic addresses | 99 | 0 |
| Stores with literal addresses | 0 | 99 |
| Reads with dynamic addresses | 13 | 0 |
| Reads with literal addresses | 0 | 13 |

Residual counts include tag guards and updates. These are per-edge DAG counts,
not globally unique model nodes. The specialized edges cover 20 edges from
helper `00000000008388c0` and 14 from `00000000003c0600`. Literal stores include
CPU-object addresses as well as stack addresses. This is evidence of simpler
inputs for FSOA's address reasoning, not evidence that FSOA completes or runs
faster.[^results]

All **740 edge records are identical** between ABI/32 and Prepared/32. Their
initializers and context facts differ. The additional byte facts increased the
observed runtime without changing those edge records at this budget. This does
**not** establish their worth, their usefulness at other budgets, or the value
of the experiment. No cost/benefit conclusion is supported by these measurements.

## Checked proof scope

The following declarations passed Lean checking:[^core]

- `entry_exact`: the symbolic ABI initializer is the supplied initializer.
- `source_edges_coherent`: all 706 source PCs fit 64 bits, and each `nextPC`
  expression is exactly the update of the existing RIP field.
- `source_step_exact`, `source_successor_coherent`, and `restore_entry`: the
  Unit-control representation corresponds to the original Nat-control model,
  including closure under original source successors.
- `residual_correct` and `preparedResidual_correct`: actual UTEM projector
  correctness instantiated for these models and the supplied guest observation.
- `preparedEntry_exact`: binding fixture bytes changes no prepared input memory.
- `mapping_unchanged`: erasing UTEM's tag preserves the supplied guest relation.

The axiom audit reports only `propext`, `Classical.choice`, and `Quot.sound`
(`source_edges_coherent` reports only `propext`). No admitted proof or new axiom
was introduced. The theorems remain parameterized by `FPInterpretation`.
The audit also prints UTEM's forward and backward graph theorems.[^audit]

The audit's service subsequently failed on benchmark-driver type errors, **after**
the library and audit succeeded. Those driver errors were fixed; the three
successful execution logs establish that the corrected driver ran. Do not call
that earlier combined service an overall passing run.

This proves correspondence to the supplied extracted model. It is not a fresh
proof that QEMU's binary implements the guest ISA. No state-erasure proof,
guest-only `Submission`, FSOA completion proof, or executable serialization
roundtrip proof is claimed. Export checks validate format, references, root
counts, and metrics; the in-memory Lean residual carries the semantic proof.

## Unfinished work and live attempt at stopping

`LiftMapping.lean` is an **unchecked draft**, explicitly excluded from the Lake
library roots and audit. It starts adapting the existing symbolic mapping to the
added source tag. No actual `Fsoa.Compiler.Problem` adapter or compiler comparison
has been completed. Preserve this distinction when resuming.

The deeper ABI/128 attempt was still running at **02:48:22 PST on November 15**,
with about 267 CPU seconds accumulated and approximately 467 MB current cgroup
memory. `ExecMainStatus=0` while running is not a success result. Its unit is
`fsoa-utem-abi128-20261115.service` on the test host, with a ten-minute runtime limit
from its 02:43:54 PST launch. Approximately **02:53:54 PST is the runtime-limit
boundary, not an estimated completion time**. No terminal result or complete
export was available at the recorded stopping check.[^pending]

Raw execution logs and traces are withheld. A timeout is inconclusive.

## Preserved work

- `317314c`: initial isolated experiment.
- `b6c6434053c36bb2e2a3da854de1bd523f8a6a4b`: checked source/initializer proof fixes.
- `a9e1874041ea0996172f45b31577250e39010578`: completed residual artifacts, logs,
  timing correction, and explicitly unchecked mapping draft.

All edits remain in the requested isolated workspace and under
`trials/fild/Candidate/Utem/`. No sibling FSOA source was edited. Nothing was
pushed or merged. A remote cache-symlink mishap was disclosed; the user explicitly
declined recovery. It does not affect the preserved local source or completed
residual evidence. The separate CR8 attempt was canceled before implementation.

[^core]: FSOA experiment at `b6c6434053c36bb2e2a3da854de1bd523f8a6a4b`, `trials/fild/Candidate/Utem/FildUtem.lean`, `Prepared.lean`, and `SourceBridge.lean`, named declarations above. Fixed source/mapping baseline: FSOA `99da65855170f946ac7d136e6d8b3b727d7df4c7`, `Fsoa/Fild/Source.lean`, `Binding.lean`, `GuestState.lean`, and `Projection.lean`.
[^results]: FSOA experiment at `a9e1874041ea0996172f45b31577250e39010578`, `trials/fild/Candidate/Utem/evidence/`: `fsoa-utem-abi0-20261115.log`, `fsoa-utem-abi32-20261115.log`, `fsoa-utem-prepared32-20261115.log`, `metrics-initial.json`, the three `*.jsonl.gz` residuals, and `artifact-hashes.json`.
[^audit]: FSOA experiment at `a9e1874041ea0996172f45b31577250e39010578`, `trials/fild/Candidate/Utem/evidence/proof-audit-and-driver-check.log`, successful library build and named axiom outputs before the subsequent driver errors. UTEM at `330bd77b22551827454c900862dab3b3501fb06a`, `Reference/Projector.lean`, `project_correct`; `Reference/GraphCorrect.lean`, `graph_forward` and `graph_backward`.
[^pending]: FSOA experiment at `a9e1874041ea0996172f45b31577250e39010578`, `trials/fild/Candidate/Utem/evidence/abi128-status-at-stop.log`, recorded live status and input source hashes.
