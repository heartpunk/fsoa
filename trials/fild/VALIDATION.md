# Fixed-contract validation

## Checked revision and command

Code revision: `5c2d9a678919665fe86f7f34a1ee4b073cb575d7`.
On NixOS, `nix develop --no-write-lock-file --command env LEAN_NUM_THREADS=1
bash trials/fild/check.sh --contract-only` passed in systemd unit
`fsoa-final-integrated-contract-v2`: exit success, 216.481 CPU seconds,
218.174 wall seconds, 2.5 GiB peak; limits 6 GiB, no swap, one CPU.
This includes `coverage`, `entry_bijection`, and their axiom reports.
The final Direct proof took 69 s, Roundtrip 2.8 s, and Preparation 4.5 s.

## Review and proof basis

The main Astra approved the repaired contract at `dac68f0d` and the final
GuestDirect cleanup at `bf4e6fa8`. Both independent Astras approved the full
semantic contract at `c02c8a9d` and independently approved the final cleanup
at `5c2d9a67`. Each checked both technical correctness and fit to purpose.
The final locality change prevents imported parser-keyword conflicts.

Proof dependencies are Lean's standard logical axioms plus the pinned native
`bv_decide` checker for named packing, mask, and flags identities. There is
no `sorryAx`. This is not a claim of pure kernel reduction. Contained,
tractable `bv_decide` proofs are permitted by the user.

The bank refactor preserves all 52 ordered fields in both contexts,
correspondence pairs, projections, reads, and writes. Both independent
reviewers checked the macro ordering and structural comparison.
The empty candidate was rejected by `CheckCandidate.lean` for its missing
`submission` in NixOS unit `fsoa-empty-candidate-check`; the candidate and
checker have not changed since that negative check.

## Source evidence and limits

Independent review checked all eight artifact hashes and all 269 static
fixture bytes. Direct typed-AST comparison matched the six generated Lean
source modules against their pinned JSON: 706 edges, 91 updates per edge,
and 65,658 guard/next-PC/update roots, including ordering.
Compiled QEMU CPU/APIC offsets were not independently rechecked against a
retained layout-probe output during these reviews; no mismatch was found.

The fixed contract and preparation are ready for the proposed experiment.
No new Luna trial has been launched, and no candidate transition rewrite
has been proved. Guest instruction decoding and operand loading remain
outside this fixed-input helper trial.
