# FSOA

FSOA studies which state a machine can discard while preserving the specified behavior.
See Fsoa/TransitionMapping.lean for the relation and trials/fild/README.md for the fixed-input experiment.

## Checking the source

Run `nix develop --command lake build Fsoa` with Git access to the pinned dependencies.
For the fixed-input trial use `nix develop --command bash trials/fild/check.sh`.
The Bazel target `//:Fsoa.Compiler` requires a compatible IFRL and AYXG supplied by the suite root.
The Lake and suite dependency graphs differ. See the known gaps below.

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
Fsoa/TransitionMapping.lean imports Ayxg.WeakBisimulation, which is absent
from the current Lake pin. The Lake commands above require an updated
compatible pin. A successful Bazel query does not establish proof completion.
