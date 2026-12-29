#!/usr/bin/env bash
set -euo pipefail
# From this directory, inside the root FSOA nix develop shell.
export LEAN_NUM_THREADS=2
# Build every materialized helper sequentially, as in the root trial checker.
for source in ../../../../Fsoa/Fild/Source0*.lean; do
  module=${source##*/}
  lake --log-level=error build "Fsoa.Fild.${module%.lean}"
done
lake --log-level=error build FildUtem
lake env lean Audit.lean
