#!/usr/bin/env bash
set -euo pipefail

# Resolve the transition API before compiling the extracted source modules.
export LEAN_NUM_THREADS=1
# Lake needs the same generated queue source as AYXG's Bazel graph.
lake env true
ayxg=.lake/packages/ayxg
queue="$ayxg/Ayxg/CooperativeQueue.lean"
rule=$(sed -n '/name = "mettapedia_queue"/,/^)/p' "$ayxg/MODULE.bazel")
url=$(printf '%s\n' "$rule" | cut -d '"' -f2 | grep '^https://raw.githubusercontent.com/zariuq/MeTTapedia/')
digest=$(printf '%s\n' "$rule" | grep 'sha256 =' | cut -d '"' -f2)
[[ $digest =~ ^[0-9a-f]{64}$ ]]
if [[ ! -e "$queue" ]]; then
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  curl --fail --silent --show-error "$url" -o "$tmp"
  printf '%s  %s\n' "$digest" "$tmp" | sha256sum -c -
  cp "$tmp" "$queue"
fi
printf '%s  %s\n' "$digest" "$queue" | sha256sum -c -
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
