# FSOA

FSOA studies which state a machine can discard while preserving the specified behavior.
See Fsoa/TransitionMapping.lean for the relation and trials/fild/README.md for the fixed-input experiment.

## Checking the source

The root Lake package needs a compatible AYXG revision before the following
commands can succeed. The current pin lacks `Ayxg.WeakBisimulation`.
Once the dependencies are aligned, run these from the repository root with
Git access to the dependencies.

```sh
nix develop --no-write-lock-file --command lake build Fsoa
nix develop --no-write-lock-file --command bash trials/fild/check.sh --contract-only
```

The second command checks the fixed contract. The [candidate](trials/fild/Candidate.lean)
is a starter with no submission, so the full trial checker is expected to fail.
See the [trial instructions](trials/fild/README.md) for the proof obligation.

The Bazel target `//:Fsoa.Compiler` requires compatible IFRL and AYXG versions
supplied by the suite root. Its dependency graph differs from Lake's.

The FILD Lean models are materialized from extracted QEMU reference data.
The original JSON, raw benchmark traces and run logs are omitted. Historical
reports identify private revisions and measurements, not reproducible test results.
For the extraction helper set FILD_OUTPUT, WRUH_SOURCE, FILD_BINARY and
FILD_DISCOVERY to the output directory, extractor source root, pinned input
binary and candidate manifest respectively. The helper only covers a subset
of the reference functions.

## License

SPDX-License-Identifier: GPL-3.0-or-later

Original project work is available under the GNU GPL version 3 or later (LICENSE).
Third-party material retains its own terms. Fsoa/Fild/GuestFlags.lean credits
Fabrice Bellard's QEMU code and identifies the source files translated into Lean.
The original code is LGPL-2.1-or-later (LICENSES/LGPL-2.1-or-later.txt).
The extracted FILD models and tables are QEMU-derived. This notice makes no
independent licensing claim for that material. See [the scoped source notices](THIRD-PARTY.md).

## Known gaps

The empty-request branch of Fsoa.Compiler.compile still uses `sorry`.
The root Lake and Nix files pin AYXG at `324752a`. The [nested UTEM
experiment](trials/fild/Candidate/Utem/README.md) pins `7f93f63`. Both AYXG
revisions specify Lean 4.34.0, while both FSOA packages specify Lean 4.36.0.
Neither revision provides the module imported by `Fsoa/TransitionMapping.lean`.
A successful Bazel query does not establish proof completion.
