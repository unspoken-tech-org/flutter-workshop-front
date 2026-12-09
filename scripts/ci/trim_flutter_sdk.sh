#!/usr/bin/env bash
set -euo pipefail

# Removes from a Flutter SDK what analyze and unit tests on Linux never use:
# engine artifacts of other platforms, the web SDK and the git history. Meant
# for the CI runner only; never run it on a development SDK.
#
#   bash scripts/ci/trim_flutter_sdk.sh <flutter-root>
sdk="${1:?usage: trim_flutter_sdk.sh <flutter-root>}"
[[ -x "$sdk/bin/flutter" ]] || { echo "not a Flutter SDK: $sdk" >&2; exit 1; }
[[ "${CI:-}" == "true" ]] || { echo "refusing to trim an SDK outside CI" >&2; exit 1; }

du -sh "$sdk"

cache="$sdk/bin/cache"
rm -rf "$cache/flutter_web_sdk" "$cache/downloads"
find "$cache/artifacts/engine" -mindepth 1 -maxdepth 1 -type d \
  ! -name common ! -name linux-x64 -exec rm -rf {} +

# The flutter tool needs HEAD and the version tag, not the history.
tag="$(git -C "$sdk" describe --tags --exact-match HEAD)"
head="$(git -C "$sdk" rev-parse HEAD)"
git -C "$sdk" for-each-ref --format='%(refname)' |
  { grep -vxF -e "refs/tags/$tag" -e "$(git -C "$sdk" symbolic-ref -q HEAD || true)" || true; } |
  sed 's/^/delete /' | git -C "$sdk" update-ref --no-deref --stdin
rm -f "$sdk/.git/FETCH_HEAD" "$sdk/.git/ORIG_HEAD"
echo "$head" > "$sdk/.git/shallow"
git -C "$sdk" reflog expire --expire=now --all
git -C "$sdk" gc --quiet --prune=now

du -sh "$sdk"
