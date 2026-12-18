#!/usr/bin/env bash
set -euo pipefail

# Focused local verification for flutter-workshop-front.
# Ensures `.dart_tool/package_config.json` exists before `dart format` so CI formatting matches.
#
# Usage:
#   bash scripts/check-local.sh [test_files...]   # format check + analyze + focused tests + architecture_test
#   bash scripts/check-local.sh --all             # format check + analyze + full flutter test suite
#   bash scripts/check-local.sh --fix [args...]   # auto-format lib/test before verifying

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

RUN_ALL=0
AUTO_FIX=0
FORCE_PUB_GET=0
TESTS=()

while (( $# )); do
  case "$1" in
    --all) RUN_ALL=1; shift ;;
    --fix) AUTO_FIX=1; shift ;;
    --pub-get) FORCE_PUB_GET=1; shift ;;
    -h|--help)
      sed -n '3,10p' "$0"
      exit 0
      ;;
    *) TESTS+=("$1"); shift ;;
  esac
done

if (( FORCE_PUB_GET )) || [[ ! -f ".dart_tool/package_config.json" ]]; then
  echo "==> flutter pub get"
  flutter pub get
fi

if (( AUTO_FIX )); then
  echo "==> dart format lib test"
  dart format lib test
fi

echo "==> dart format --output=none --set-exit-if-changed lib test"
dart format --output=none --set-exit-if-changed lib test

echo "==> flutter analyze"
flutter analyze

if (( RUN_ALL )); then
  echo "==> flutter test (full suite)"
  flutter test
elif (( ${#TESTS[@]} > 0 )); then
  echo "==> flutter test ${TESTS[*]} test/architecture/architecture_test.dart"
  flutter test "${TESTS[@]}" test/architecture/architecture_test.dart
else
  echo "==> flutter test test/architecture/architecture_test.dart"
  flutter test test/architecture/architecture_test.dart
fi
