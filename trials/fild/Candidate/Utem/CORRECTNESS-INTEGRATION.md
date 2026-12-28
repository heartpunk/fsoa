# Shared correctness propagation — 2026-11-19

This workspace now carries the canonical shared `Fsoa.Compiler.Problem.Correct`
implementation and direct assembler together. There is no local duplicate or
compatibility alias. The canonical `Fsoa.Fild.OperandCorrect` applies that shared
criterion to the supplied operand-indexed problem; the submission checker checks
it for the actual candidate program.

## Exact ancestry and preservation

Before: `6160c905e7cb2e19df419261c6887fc05e135872` (clean).
Common ancestor: `99da65855170f946ac7d136e6d8b3b727d7df4c7`.
Canonical input: `818d4d1c867f47b5cdcefa4872748607500d5738`, including
`f3dd51a42c6fab5088b5fa77ec3058505431b818` and the direct assembler repair
`03cfe15f3ee53327e7a44443df97d05a19b7ac27`.
After rebase: `27b0c770088d6a84aebcdd9cb7a3558a4ee61430`.

The four local commits were rebased without conflicts. `git range-diff` reports
all four patches unchanged:

| Original | Rebased |
| --- | --- |
| `317314c` | `37e9e92a41b0ea77e2a3daabe477b1a3de5b7486` |
| `b6c6434` | `056353f681f7a28f4c0ec149108b01d5306ad8f2` |
| `a9e1874` | `64aee94dc8e553e84114cd64e3dea4498f1614b3` |
| `6160c90` | `27b0c770088d6a84aebcdd9cb7a3558a4ee61430` |

The pre-integration history remains reachable through
`archive/utem-before-correctness-6160c90`. The specialization definitions,
proofs, residual artifacts, historical logs/report, and unchecked mapping-adapter
draft were carried over. Immediately after rebase the entire UTEM experiment
directory was byte-identical to the original checkpoint.

The supplied bundle required ancestor `d8c5eaa71f90ccc4cb355e9f065d084fc812ba7a`,
which this older workspace lacked. A read-only local fetch from the supplied
canonical checkout obtained the exact requested commit and its ancestry; no
network fetch or change to that checkout was needed.

## Integration adjustment

The nested UTEM package explicitly overrode AYXG with the historical
`324752afe80b05d7fd8854834725cf5ee360f173` revision. Its Lake declaration and
manifest now use canonical FSOA's `7f93f63bc1975988c4009808134c2f3dd20d3313`.
UTEM itself remains pinned to `330bd77b22551827454c900862dab3b3501fb06a`.
This dependency alignment is a new integration change, not a retroactive change
to the provenance of the November 15 measurements.

The existing `Futamura.Sketch.ProjectionCorrect` proofs concern UTEM's
specialization transformation. They are not an alternative FSOA compiler
criterion. Historical `Fild.CorrectProjection` retains its separate meaning as
specified in the canonical integration notes. `LiftMapping.lean` remains an
unchecked state-mapping draft, not a completed `Problem` adapter or correctness
proof. No new compiler criterion was added to it.

## Offline verification and limits

Completed without builds, remote access, or network dependencies:

- Canonical ancestry checks include both correctness unification and direct repair.
- All 111 files tracked by canonical `818d4d1` match that revision byte-for-byte.
- Range comparison confirms all four specialization patches survived unchanged.
- Root and nested package AYXG pins agree.
- The three compressed historical residuals retain their original content hashes.
- Existing offline analysis reproduces every stored metric (ignoring input path names).
- `git diff --check` passes.

**Lean typechecking is not revalidated.** This workspace has neither root nor
nested `.lake` caches, and no Lean executable was found on PATH. Mac Lean builds
are outside the standing execution policy; no remote build was launched because
this propagation was explicitly requested offline. In particular, the old
passing audit does not establish UTEM compatibility with the newly aligned AYXG
revision. That check remains outstanding, as does the previously unfinished
FSOA residual adapter. The canonical candidate remains a starter, not a newly
proved FILD submission.

No push, paid inference, merge, or edit to another owner's workspace was made.
The previous experimental goal has not been resumed by this propagation.
