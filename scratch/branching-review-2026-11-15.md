# FSOA branching review and mapping history

Reviewed revision: `bc98e51646eaa62dbc1f8e55086cd793a073ba69`. This records the recent source review, interim Astra findings, and the observed FILD first wave. It is not a claim that branching or the compiler is complete. Historical checks and subsequent validation are identified separately below.

## Subsequent input-contract repair

The repair in commit `1220641` requires `Problem.entryCovered` and derives a unique mapped target for every entry state. FILD's entry now combines the ABI register selector with the **same** `sourceValidExpr` used by its `LosslessStateMapping`; memory remains symbolic. The source expression covers the fixed fixture bytes, x87, guest control, lazy flags, virtual-APIC backing, and APIC separation. Lean checked `sourceValid_iff_prepared` and `abiEntry_prepared`: the source domain is exactly the existing `GuestPreparation.Prepared`, and the entry is exactly ABI registers plus that preparation. Neither theorem depends on `sorry`.

The generic contract, complete mapping, FILD problem constructor, and entry definitions typechecked remotely. The earlier all-operands first-wave evaluation `fsoa-prepared-entry-final-20261115a` was stopped with the user's approval after the operand-indexed runner superseded it; its log is preserved. The existing `compile` final-assembly `sorry` remains, and this repair does not prove branching or establish that emitted programs satisfy the FILD projection contract. The losslessness proof depends on pre-existing native bit-vector decision axioms.

After the user requested constraint-level unification with the operand-parameterized contract, the FILD runner was changed to a family of compiler problems indexed by RAM and operand, matching `TargetProgram`'s parameters. Lean checked universally that the selected entry is exactly that operand's ABI state plus `Prepared`, that every prepared operand entry has the projection contract's guest observation at the compiler boundary, and that the boundary is exactly `Prepared` together with `GuestState.Relates`. This does not construct or prove the target program for any operand.

At the user's request, the executable `#eval` probes were removed from `CompilerRun.lean`. A proof-only `lake build Fsoa.Fild.CompilerRun` passed as `fsoa-contract-no-probes-20261115a` in about 20 seconds. The first-wave compiler probe now lives separately in `scratch/FildFirstWave.lean` and is running as `fsoa-first-wave-separate-20261115a`; it has not yet returned a result. The old module build `fsoa-operand-entry-run-20261115a` was still running its embedded probes when this was recorded; user approval to stop it is pending.

A focused timing check (`fsoa-one-worklist-20261115a`) evaluated the actual one-edge FILD entry worklist to one ready edge in 15.5 seconds including startup. The separate `entryResult 0` check (`fsoa-one-entry-20261115a`), which builds the same one-edge worklist and then calls `translateEdge`, was still running after more than 116 seconds of CPU time. Thus the observed one-edge delay is after worklist construction; the precise operation inside translation is not yet identified. This is a diagnostic of the real FILD entry, not a substitute for the full first-wave run.

A downstream compiler-target check (`fsoa-contract-downstream-20261115a`) failed in `Fsoa.Compiler.Factor` and `Fsoa.Compiler.Compilation`. A comparison using the starting `bc98e51` compiler contract (`fsoa-contract-baseline-20261115a`) failed in the same two modules: `Factor` already references the removed `projection` and `binding` fields, while `Compilation` already targets obsolete compiler declarations and proof shapes. One subsequent `Factor` tactic error changed shape after the contract edit. The failed batch does not establish that every other requested downstream target was checked.

## How the separate constraints arose

- **November 13, 12:31:** `e9fc8e3242eb5006f24acd3886b02279d5b41eb7` introduced `StateSpaces` in `Fsoa/Mapping.lean`. It contained `source`, `target`, `sourceValid`, and `targetValid`; its original comment said the schemas and valid-state domains were fixed independently of the mapping. This originated in the general mapping work, before the FILD compiler integration.
- **November 13, 18:09:** `dc3131e` introduced FILD's `GuestPreparation.Prepared`, a separate proposition about the memory supplied to FILD, including the x87 and guest-control conditions and APIC separation.
- **November 14, 14:53:** `8efb2294d78ba30eb8adeac37c2b6d72624f7889` placed `spaces`, `quotient`, and `mapping` alongside independently supplied `region`, `entry`, and `exit` in the compiler `Problem`. There was no field establishing that the entry's states satisfy the mapping's source domain. The in-place restoration at `0336fe7f8857b8be894e783b8ea1e48b902d31a4` retained this separation.
- **November 14, 15:31:** `44ec22cbeb47991b68350baa2270b88f458f42b1` made the connection an obligation in `CorrectUsing`: `∀ s, p.entry.Holds s → p.spaces.sourceValid.Holds s.env`. It did not make it a fact established by `Problem` or its FILD construction.
- **November 14, 22:27–22:51:** `ae8c94163f3b2d952533a0d1993da9fa1adfd97d` added the FILD compiler mapping; `05b3c31b0e07f9db96cf003e0fdef3bb0645c48b` supplied that mapping and a separate entry to the compiler; `8e38347897d18ca3b9e943b01c33b4ce9662e454` ran it with an entry constrained only by the program counter. That already admitted memories outside the mapping's source domain.
- **November 15, 01:23–01:41:** `79de7e3a8de9de719071708bd16dfd77b7865129` replaced the PC-only entry with the ABI entry; `f858c5956089971ac1aa4f03d9c904ce6ec79735` proved its exact shape, leaving memory arbitrary. `bdfe953e2a74eb11d5a6ecbd7294dce74392d8e2` added the requested APIC separation condition to the mapping domain. The mismatch already existed before this addition.

The entry and the mapping domain serve different roles: the entry describes starting states, while `sourceValid` describes the source states covered by the mapping. Their predicates need not be identical. The defect is that they were supplied independently without ensuring the starting states are covered. The user's hypothesis is right about the integration failure: FILD reused this separation without bringing its entry and mapping conditions into agreement. The underlying separation, however, was introduced earlier in the generic contract. The history does not establish why that choice was made.

**Contract repair:** The entry, state-space domains, and lossless mapping must form one coherent, well-formed input. Either unify their representation or require their compatibility when that input is constructed. In particular, construction must establish `∀ s, entry.Holds s → sourceValid.Holds s.env`; this must not be deferred as an unproven compiler correctness obligation. The actual entry must remain the entry: do not silently strengthen it or discard admitted behavior to make the implication true.

## The concrete FILD inconsistency

At the reviewed revision, `abiEntry` fixes the ABI register values but allows arbitrary source memory. The FILD mapping's `sourceValid` includes the x87 requirement `fpstt < 8`. Memory filled with `0xff` satisfies the ABI entry but makes the x87 read `0xffffffff`, outside that domain. Thus the following existing correctness obligation is false for that FILD problem:

```lean
∀ s, p.entry.Holds s → p.spaces.sourceValid.Holds s.env
```

On November 15, the focused Lean check of the entry counterexample proved that the source domain rejects `sourceEntryWithMemory 0 (fun _ => 0xff)`. It ran successfully on NixOS as `fsoa-entry-counterexample-20261115b`; the entry's arbitrary-memory property is the existing `abiEntry_exact` theorem. This is a concrete contradiction, not just an unproved implication.

`GuestPreparation.Prepared` supplies conditions sufficient for the mapping's domain, but the ABI-entry theorem does not say that the arbitrary memory is prepared. The first-wave certificate assumes a boundary relation; it does not prove the entry-to-domain implication. This is a concrete contract-integration defect, not evidence that the compiler should execute a concrete memory. See `Fsoa/Fild/CompilerRun.lean`, `Fsoa/Fild/CompilerMapping.lean`, `Fsoa/Fild/GuestPreparation.lean`, and `Fsoa/Compiler.lean` at the reviewed revision.

The x87 restriction is present on both sides: `Fild.correspondence` equates the 32-bit source `fpstt` with target `x87_top`, and `Fild.targetValid` requires that target value to be less than eight. Thus simply dropping the source-side test cannot make the current mapping cover arbitrary ABI memory: the equal target would still fail its domain. Extending the mapping to cover the unchanged ABI entry requires corresponding target-domain and bijection-proof changes as well. Guest-control validity and APIC separation are additional source-domain constraints; whether and how their domains can be expanded must likewise be justified rather than assumed.

## What the first-wave run actually showed

The earlier NixOS check for this revision reported:

```text
entryWorklist: (ready=1, remaining=705, pendingComparison=0)
firstWave:     (translated=1, requests=0, unfinished=0, ready=1,
                remaining=704, pendingComparison=0, stalled=0)
```

The translated FILD entry edge goes from `0xc388c0` to `0xc388c1` and has one explicit successor. It is not a branching-instruction test. The successor was queued; the run did not process the rest of the graph. A separate small scratch check exercised two alternatives, including a false guard, and queued their candidates; that observation is not a general branching proof.

## Findings requiring repair

1. **Guard and unreachable post-state.** `TranslatedStep` requires its update to preserve the mapping domain under the accumulated condition, without also requiring the edge's own guard. For a domain `x ∈ {0,1}`, edge guard `x = 0`, and update `x := x + 1`, the only enabled update takes `0` to `1`. The current obligation also asks whether updating `1` gives a domain state, although that edge cannot be taken there. This is an unnecessarily strong obligation about an unreachable post-state, not evidence of an incorrectly translated output. See `Fsoa/Compiler.lean:127` and `Fsoa/Compiler/Compile.lean`'s `translateEdge` proof.

2. **Prior update is not composed into the next translation.** `enqueueSuccessors` computes `prior := item.prior.compose edge.label` and uses its update when finding successors. But `translateEdge` takes `item.prior.guard` as its condition and handles the next edge separately; it does not compose the prior update into that edge's guard and update. After a PC-changing edge, the prior PC guard and the successor PC guard can refer to different stages as though they were the same state. The intended symbolic operation is AYXG composition: the right guard is substituted through the left update, and the updates are composed. Evaluations in proof propositions give expression semantics; they do not mean the compiler executes a concrete state. See `Fsoa/Compiler/Compile.lean:113` and `:919`.

3. **No general proof of branch queue coverage.** `entryMatches` recognizes particular syntactic conjunctions, while unresolved control comparisons go to `pendingComparison`. Consequently, the observed FILD queue result does not establish that every applicable alternative is queued in general. No theorem currently establishes that `firstWave` or `enqueueSuccessors` covers the requested alternatives. See `Fsoa/Compiler/Compile.lean:79`, `:113`, and `:1149`.

4. **The compiler is incomplete.** `firstWave` processes only the initial ready items. The no-request branch of `compile` still contains `sorry` (`Fsoa/Compiler/Compile.lean:1185`). The earlier check demonstrates the first-wave computation and associated checked code, not a finished compiler or a proof that branching is handled end to end.

The three Astra reviews were interrupted and supplied interim findings; they did not deliver final sign-offs. This report makes no new claim that the defects have been repaired.
