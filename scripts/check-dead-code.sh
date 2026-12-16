#!/usr/bin/env bash
set -uo pipefail

# Runs bancolombia/dart-code-linter (unused files + unused code) using an
# isolated PUB_CACHE so pubspec.yaml / pubspec.lock stay untouched.
#
#   bash scripts/check-dead-code.sh
#
# Environment overrides:
#   DCL_VERSION    dart_code_linter version (default: 4.4.5)
#   DCL_PUB_CACHE  isolated pub cache dir (default: ${XDG_CACHE_HOME:-$HOME/.cache}/dcl-pub)

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<'EOF'
Usage: bash scripts/check-dead-code.sh

Checks for unused files and dead code using dart_code_linter in an isolated
PUB_CACHE (does not modify pubspec.yaml or pubspec.lock).

Checks executed:
  1. check-unused-files lib
  2. check-unused-files lib test integration_test
  3. check-unused-code --analyze-private-members lib
  4. check-unused-code --analyze-private-members lib test integration_test

Environment variables:
  DCL_VERSION    dart_code_linter version (default: 4.4.5)
  DCL_PUB_CACHE  isolated pub cache path (default: ${XDG_CACHE_HOME:-$HOME/.cache}/dcl-pub)
EOF
  exit 0
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

DCL_VERSION="${DCL_VERSION:-4.4.5}"
DCL_PUB_CACHE="${DCL_PUB_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/dcl-pub}"
EXCLUDES='{**/*.g.dart,**/*.freezed.dart,**/*.mocks.dart}'

metrics_bin="$DCL_PUB_CACHE/bin/metrics"
version_stamp="$DCL_PUB_CACHE/.dcl-version"

if [[ ! -x "$metrics_bin" ]] || [[ "$(cat "$version_stamp" 2>/dev/null || true)" != "$DCL_VERSION" ]]; then
  echo "Installing dart_code_linter $DCL_VERSION into isolated cache ($DCL_PUB_CACHE)..."
  mkdir -p "$DCL_PUB_CACHE"
  if ! PUB_CACHE="$DCL_PUB_CACHE" dart pub global activate dart_code_linter "$DCL_VERSION"; then
    echo "ERROR: failed to activate dart_code_linter $DCL_VERSION" >&2
    exit 1
  fi
  printf '%s\n' "$DCL_VERSION" > "$version_stamp"
fi

logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

names=(
  "check-unused-files lib"
  "check-unused-files lib test integration_test"
  "check-unused-code (--analyze-private-members) lib"
  "check-unused-code (--analyze-private-members) lib test integration_test"
)
pids=()

PUB_CACHE="$DCL_PUB_CACHE" "$metrics_bin" \
  check-unused-files lib --monorepo --exclude="$EXCLUDES" \
  > "$logs/0" 2>&1 &
pids+=($!)

PUB_CACHE="$DCL_PUB_CACHE" "$metrics_bin" \
  check-unused-files lib test integration_test --monorepo --exclude="$EXCLUDES" \
  > "$logs/1" 2>&1 &
pids+=($!)

PUB_CACHE="$DCL_PUB_CACHE" "$metrics_bin" \
  check-unused-code lib --monorepo --analyze-private-members --exclude="$EXCLUDES" \
  > "$logs/2" 2>&1 &
pids+=($!)

PUB_CACHE="$DCL_PUB_CACHE" "$metrics_bin" \
  check-unused-code lib test integration_test --monorepo --analyze-private-members --exclude="$EXCLUDES" \
  > "$logs/3" 2>&1 &
pids+=($!)

failed=()
for i in "${!names[@]}"; do
  name="${names[$i]}"
  if wait "${pids[$i]}"; then
    echo "==> OK: $name"
    cat "$logs/$i"
  else
    echo "==> FAIL: $name"
    cat "$logs/$i"
    failed+=("$name")
  fi
done

if ((${#failed[@]} > 0)); then
  echo ""
  echo "Dead code check FAILED: ${failed[*]}" >&2
  exit 1
fi

echo ""
echo "Dead code check PASSED (0 unused files, 0 unused code)."
