#!/usr/bin/env bash
set -euo pipefail

# Resolve the transition API before compiling the extracted source modules.
export LEAN_NUM_THREADS=1
lake env lean --src-deps Fsoa/TransitionMapping.lean |
  while IFS= read -r source; do
    if [[ ! -f "$source" ]]; then
      printf 'Missing source imported by Fsoa.TransitionMapping: %s\n' "$source" >&2
      exit 1
    fi
  done
lake build Fsoa
lake env lean --stdin <<'LEAN'
import Fsoa.Compiler.Compile
#print axioms Fsoa.Compiler.compile
LEAN

# Run both the fixed contract and the named submission checks.
bash trials/fild/check.sh
