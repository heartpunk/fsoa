#!/usr/bin/env bash
set -euo pipefail
# From this directory, inside the root FSOA nix develop shell.
export LEAN_NUM_THREADS=2
for module in Source000000000039cae0 Source00000000003a6340 Source00000000003a8ee0 Source00000000003afd30 Source00000000003c0600 Source00000000008388c0; do
  lake --log-level=error build "Fsoa.Fild.$module"
done
lake --log-level=error build FildUtem
lake env lean Audit.lean
