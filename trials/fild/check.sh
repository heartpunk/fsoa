#!/usr/bin/env bash
set -euo pipefail
# Run from the repository root inside the pinned Nix development shell.
# Keep large source-module compilation sequential even on a cold cache.
lake build Fsoa.Mapping
lake build Fsoa.Fild.Mapping
lake build Fsoa.TransitionMapping
lake build Fsoa.Fild.SourceHost
for file in Fsoa/Fild/Source0*.lean; do
  module=${file%.lean}
  module=${module//\//.}
  lake build "$module"
done
lake build Fsoa.Fild.Source
lake build Fsoa.Fild.Binding
lake build Fsoa.Fild.Projection
lake build Fsoa.Fild.GuestRepresentative.Preparation
lake env lean trials/fild/CheckContract.lean
if [[ ${1:-} == --contract-only ]]; then
  exit 0
fi
lake build Candidate
lake env lean trials/fild/CheckCandidate.lean
