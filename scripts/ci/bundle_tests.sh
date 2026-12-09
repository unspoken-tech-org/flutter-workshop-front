#!/usr/bin/env bash
set -euo pipefail

# Generates a few entry points that import every test/**/*_test.dart file.
# `flutter test` compiles and starts each test file on its own, which costs
# more than the tests themselves; with the bundles it does that only N times.
# The output goes to .dart_tool/ (ignored by git, the formatter and analyze).
#
#   bash scripts/ci/bundle_tests.sh [bundles]   prints the output directory
bundles="${1:-2}"
out=".dart_tool/ci_tests"

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

mapfile -t files < <(find test -name '*_test.dart' | LC_ALL=C sort)
((${#files[@]} > 0)) || { echo "no test files found" >&2; exit 1; }

rm -rf "$out"
mkdir -p "$out"

for ((b = 0; b < bundles; b++)); do
  {
    echo "import 'package:flutter_test/flutter_test.dart';"
    for ((i = b; i < ${#files[@]}; i += bundles)); do
      echo "import '../../${files[i]}' as t$i;"
    done
    echo "void main() {"
    for ((i = b; i < ${#files[@]}; i += bundles)); do
      echo "  group('${files[i]}', t$i.main);"
    done
    echo "}"
  } > "$out/bundle_${b}_test.dart"
done

echo "$out"
