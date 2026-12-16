"""Prints NAME=value for each Scenario constant the given tests use.

    python3 scenario_defines.py <scenario env file or ""> <test file>...

The values come from the env file an workshop-e2e-stack scenario writes. Fails when a
test uses a constant the scenario did not write.
"""

import re
import sys

env_file, tests = sys.argv[1], sys.argv[2:]
names = dict(
    re.findall(
        r"static const (\w+) =\s*String\.fromEnvironment\(\s*'(\w+)'",
        open("patrol_test/support/scenario.dart").read(),
    )
)
import os


def sources(path, seen):
    """[path] and the files it imports by relative path, transitively."""
    path = os.path.normpath(path)
    if path in seen:
        return
    seen.add(path)
    for imp in re.findall(r"^import '([^:']+)';", open(path).read(), re.M):
        sources(os.path.join(os.path.dirname(path), imp), seen)


files = set()
for t in tests:
    sources(t, files)
used = sorted({m for f in files for m in re.findall(r"Scenario\.(\w+)", open(f).read())})
unknown = [u for u in used if u not in names]
if unknown:
    sys.exit(f"not in scenario.dart: {', '.join(unknown)}")

values = {}
if env_file:
    for line in open(env_file):
        key, sep, value = line.rstrip("\n").partition("=")
        if sep:
            values[key] = value
missing = [names[u] for u in used if not values.get(names[u])]
if missing:
    sys.exit(f"the scenario did not write {', '.join(missing)}")
for u in used:
    print(f"{names[u]}={values[names[u]]}")
