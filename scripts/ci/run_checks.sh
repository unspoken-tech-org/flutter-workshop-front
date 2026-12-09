#!/usr/bin/env bash
set -uo pipefail

# Runs format, analyze and the bundled tests at the same time and fails if any
# of them fails. Logs are printed one check at a time, never interleaved.
#
#   bash scripts/ci/run_checks.sh
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1

tests="$(bash scripts/ci/bundle_tests.sh 2)" || exit 1
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

names=(Format Analyze Test)
pids=()

dart format --output=none --set-exit-if-changed . > "$logs/Format" 2>&1 &
pids+=($!)
flutter analyze --fatal-infos > "$logs/Analyze" 2>&1 &
pids+=($!)
flutter test --concurrency=2 "$tests" > "$logs/Test" 2>&1 &
pids+=($!)

failed=()
for i in "${!names[@]}"; do
  name="${names[i]}"
  if wait "${pids[i]}"; then
    echo "::group::$name: passed"
    cat "$logs/$name"
    echo "::endgroup::"
  else
    failed+=("$name")
    echo "$name: FAILED"
    cat "$logs/$name"
  fi
done

if ((${#failed[@]} > 0)); then
  echo "::error::failed: ${failed[*]}"
  exit 1
fi
