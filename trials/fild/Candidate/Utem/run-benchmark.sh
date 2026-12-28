#!/usr/bin/env bash
set -euo pipefail
export LEAN_NUM_THREADS=2
report_resources() {
  local status=$?
  local group
  group=$(cut -d: -f3 /proc/self/cgroup)
  printf 'exit_status=%s\n' "$status"
  for resource in memory.peak memory.events cpu.stat; do
    printf 'resource=%s\n' "$resource"
    cat "/sys/fs/cgroup${group}/${resource}"
  done
  exit "$status"
}
trap report_resources EXIT
printf 'snapshot_commit=%s\n' "$(git rev-parse HEAD)"
date -u +'%Y-%m-%dT%H:%M:%SZ'
sha256sum Benchmark.lean FildUtem.lean Prepared.lean SourceBridge.lean lake-manifest.json
budget=${1:?context budget required}
profile=${2:?profile required}
mkdir -p evidence
lake env lean --run Benchmark.lean "$budget" "evidence/${profile}-${budget}.jsonl" "$profile"
