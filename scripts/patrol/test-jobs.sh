#!/usr/bin/env bash
# Offline tests of `run.sh linux --jobs N` (run_jobs.py).
#
# A fake checkout in mktemp -d gets the real run.sh, run_jobs.py and
# headless_kwin.sh. The stack, dart and KWin are stubs: they write what happens to
# $EVENTS and leave the same kind of things behind (daemons, sockets, a file per
# database). No stack, Flutter or KWin is used.
set -uo pipefail

SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/patrol-jobs-test.XXXXXX")"
FRONT="$T/front" STACK="$T/stack" EVENTS="$T/events" OUT="$T/output"
mkdir -p "$T"/{bin,run,tmp,cache,databases} "$STACK"/{scripts,db/scenarios,.runs}

fails=0
ok() { echo "ok   $1"; }
fail() { # <description> <detail>
  echo "FAIL $1: $2"
  sed 's/^/     | /' "$OUT" "$EVENTS"
  fails=$((fails + 1))
}
check() { # <description> <expected> <actual>
  if [[ "$2" == "$3" ]]; then ok "$1 ($3)"; else fail "$1" "expected '$2', got '$3'"; fi
}
check_has() { # <description> <text>
  if grep -qF -- "$2" "$OUT"; then ok "$1"; else fail "$1" "'$2' not in the output"; fi
}

# Processes of these tests, from the variable all of them inherit. The adb daemons
# are apart: the runner must leave them alone.
test_pids() { # [adb]
  local environ pid name
  for environ in $(grep -lzxF "PATROL_JOBS_TEST=$T" /proc/[0-9]*/environ 2> /dev/null); do
    pid="${environ//[!0-9]/}"
    name="$(tr '\0' '\n' < "/proc/$pid/cmdline" 2> /dev/null | head -n1)"
    if [[ "${name##*/}" == adb ]]; then
      [[ "${1:-}" != adb ]] || echo "$pid"
    elif [[ -n "$name" && "${1:-}" != adb ]]; then
      echo "$pid"
    fi
  done
}
cleanup() {
  local pids
  pids="$(test_pids) $(test_pids adb)"
  # shellcheck disable=SC2086 # a list of PIDs
  [[ -z "${pids// /}" ]] || kill -KILL $pids 2> /dev/null
  rm -rf "$T"
}
trap cleanup EXIT
wait_for() { # <command>...: up to 15 s
  local _
  for _ in {1..150}; do
    "$@" && return 0
    sleep 0.1
  done
  return 1
}
event() { grep -qE -- "$1" "$EVENTS"; }
events() { grep -cE -- "$1" "$EVENTS"; }

# --- The fake checkout ----------------------------------------------------------
mkdir -p "$FRONT"/{scripts/patrol,patrol_test/support,lib} \
  "$FRONT/.agents/skills/flutter-ui-mcp/scripts"
cp "$SOURCE"/scripts/patrol/{run.sh,run_jobs.py,scenario_defines.py} "$FRONT/scripts/patrol/"
cp "$SOURCE/.agents/skills/flutter-ui-mcp/scripts/headless_kwin.sh" \
  "$FRONT/.agents/skills/flutter-ui-mcp/scripts/"
printf '/build/\n.dart_tool/\n.env\n.flutter-plugins-dependencies\n' > "$FRONT/.gitignore"
touch "$FRONT/patrol_test/support/scenario.dart"
for group in auth catalog customers_base new_order_core photos; do
  mkdir "$FRONT/patrol_test/$group"
  touch "$FRONT/patrol_test/$group"/{one,two}_test.dart
done
mkdir -p "$T/cache/workshop-patrol/5.0.0-dev.2/global_packages/patrol_cli/bin"
touch "$T/cache/workshop-patrol/5.0.0-dev.2/global_packages/patrol_cli/bin/cli.snapshot"

# --- The stubs --------------------------------------------------------------------
stub() { cat > "$1" && chmod +x "$1"; }
mkdir "$T/api" "$T/open-api"
stub "$T/api/gradlew" < /dev/null
stub "$T/open-api/gradlew" < /dev/null

stub "$STACK/scripts/lib.sh" <<'SH'
API_DIR="${API_DIR:-$T/api}"
RUNS_DIR="${E2E_RUNS_DIR:-$T/stack/.runs}"
E2E_PROXY_PORT="${E2E_PROXY_PORT:-1}" E2E_WEB_PORT=1 E2E_ADMIN_API_KEY=key
port_in_use() { false; }
e2e_psql() { [[ -z "${STUB_DB_DOWN:-}" ]]; }
e2e_s3_healthy() { true; }
SH
stub "$STACK/scripts/proxy-mode.sh" < /dev/null
stub "$STACK/scripts/db-seed.sh" <<'SH'
touch "${E2E_RUNS_DIR:-$T/stack/.runs}"/scenario-{lote_a,catalogo,fotos}.env
SH
for scenario in onda2_lote_a f28_catalogo_duplicatas f2_fotos_os; do
  stub "$STACK/db/scenarios/$scenario.sh" < /dev/null
done
# Like the real one: `up` undoes what it did on a signal, and `down` must not run
# while `up` is still working.
stub "$STACK/scripts/worker.sh" <<'SH'
#!/usr/bin/env bash
[[ "$1" == down ]] && trap '' INT TERM HUP
runs="$T/stack/.runs/workers/w$2"
mkdir -p "$runs"
echo "$1 w$2 api=$API_DIR" >> "$EVENTS"
if [[ "$1" == down ]]; then
  [[ ! -e "$runs/upping" ]] || echo "VIOLATION: down during up" >> "$EVENTS"
  if [[ -e "$T/fail-down-w$2" ]]; then rm "$T/fail-down-w$2"; exit 1; fi
  [[ "${STUB_FAIL_DOWN:-}" != "$2" ]] || exit 1
  rm -f "$T/databases/w$2" "$runs/worker.env" "$runs/api.port" "$runs/waha-group.state"
  sleep "${STUB_DOWN_SECONDS:-0}"
  exit 0
fi
[[ "${STUB_FAIL_UP:-}" != "$2" && "${STUB_FAIL_UP:-}" != all ]] || exit 1
touch "$runs/upping" "$T/databases/w$2"
trap 'sleep 0.5; rm -f "$runs/upping"; exit 130' INT TERM
sleep "${STUB_UP_SECONDS:-0}"
setsid python3 -c '
import http.server, sys
class Ok(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers()
    def log_message(self, *_): pass
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Ok)
print(server.server_port, file=open(sys.argv[1], "w"), flush=True)
server.serve_forever()' "$runs/api.port" &
echo $! > "$runs/api.pid"
until [[ -s "$runs/api.port" ]]; do sleep 0.05; done
port="$(cat "$runs/api.port")"
printf 'export %s\n' E2E_RUNS_DIR="$runs" E2E_API_PORT="$port" E2E_PROXY_PORT="$port" \
  > "$runs/worker.env"
rm -f "$runs/upping"
SH
stub "$T/bin/kwin_wayland" <<'SH'
#!/usr/bin/env python3
import os, signal, socket, sys
path = os.environ["XDG_RUNTIME_DIR"] + "/" + sys.argv[sys.argv.index("--socket") + 1]
signal.signal(signal.SIGTERM, lambda *_: (os.unlink(path), os._exit(0)))
server = socket.socket(socket.AF_UNIX)
server.bind(path)
signal.pause()
SH
# Like adb: a daemon that holds whatever it inherited.
cp "$(command -v sleep)" "$T/bin/adb"
# `pub get`: resolves what the lock says, with the native plugins of $T/plugins.
echo one > "$T/plugins"
stub "$T/bin/flutter" <<'SH'
#!/usr/bin/env bash
echo "flutter $* in ${PWD##*/}" >> "$EVENTS"
[[ "${STUB_FAIL_PUB:-}" != "${PWD##*/}" ]] || exit 65
[[ "$*" != *--offline* || -z "${STUB_NOT_CACHED:-}" ]] || exit 69
mkdir -p .dart_tool && cp pubspec.lock .dart_tool/resolved
printf '{"plugins": {"linux": [{"name": "plugin", "path": "/%s"}]}}' "$(cat "$T/plugins")" \
  > .flutter-plugins-dependencies
SH
echo 'uuid 1' > "$FRONT/pubspec.lock"
stub "$T/bin/dart" <<'SH'
#!/usr/bin/env bash
[[ "$*" =~ patrol_test/([a-z_]+)/ ]] && group="${BASH_REMATCH[1]}"
[[ "$*" =~ --app-server-port\ ([0-9]+) ]] && port="${BASH_REMATCH[1]}"
echo "start $group ${WAYLAND_DISPLAY} port=${port:-none} data=${XDG_DATA_HOME:-none}" \
  "config=$XDG_CONFIG_HOME files=$(grep -o -- --target <<< "$*" | wc -l)" >> "$EVENTS"
setsid adb 300 &
echo $! > "$T/adb.pid"
sleep "${STUB_TEST_SECONDS:-0.3}"
[[ " ${STUB_HANG:-} " != *" $group "* ]] || sleep 300
if [[ " ${STUB_KILL_KWIN:-} " == *" $group "* ]]; then
  kill -KILL "$(cat "$PATROL_OUT_DIR/kwin.pid")"
  exit 1
fi
if [[ " ${STUB_WAHA_STATE:-} " == *" $group "* ]]; then
  touch "$E2E_RUNS_DIR/waha-group.state"
  exit 1
fi
if [[ " ${STUB_KILL_API:-} " == *" $group "* ]]; then
  kill -KILL "$(cat "$E2E_RUNS_DIR/api.pid")"
  echo "❌ ${group}_test.dart"
  exit 1
fi
[[ " ${STUB_DIE:-} " != *" $group "* ]] || exec kill -KILL "$PPID"
if [[ " ${STUB_FAIL:-} " == *" $group "* ]]; then echo "❌ ${group}_test.dart"; exit 1; fi
echo "✅ ${group}_test.dart"
echo "end $group" >> "$EVENTS"
SH

printf 'MemAvailable: %s kB\n' $((64 * 1024 * 1024)) > "$T/meminfo"
export T EVENTS PATROL_JOBS_TEST="$T" PATROL_MEMINFO="$T/meminfo" PATH="$T/bin:$PATH" \
  TMPDIR="$T/tmp" XDG_RUNTIME_DIR="$T/run" XDG_CACHE_HOME="$T/cache" E2E_DIR="$STACK" \
  FLUTTER="$T/bin/flutter"
unset API_DIR WINDOW E2E_RUNS_DIR KWIN_SOCKET_SUFFIX PATROL_OUT_DIR PATROL_APP_SERVER_PORT \
  PATROL_SKIP_MEMORY_CHECK XDG_DATA_HOME
RUN="$FRONT/scripts/patrol/run.sh"

run() { # [VAR=value]... <run.sh arguments>; sets rc
  local -a vars=()
  while [[ "${1:-}" == *=* ]]; do vars+=("$1"); shift; done
  : > "$EVENTS"
  env "${vars[@]}" timeout 60 bash "$RUN" "$@" > "$OUT" 2>&1
  rc=$?
}
# Runs in the background, in its own process group, with SIGINT ignored, which is
# how bash starts any `command &` of a script. Sets pid.
start() { # [VAR=value]... <run.sh arguments>
  local -a vars=()
  while [[ "${1:-}" == *=* ]]; do vars+=("$1"); shift; done
  : > "$EVENTS"
  env "${vars[@]}" setsid bash "$RUN" "$@" > "$OUT" 2>&1 &
  pid=$!
}
leftovers() {
  # shellcheck disable=SC2046 # a list of PIDs
  [[ -z "$(test_pids)" ]] || ps -o pid=,args= -p $(test_pids | paste -sd,)
  find "$T/run" -name 'wayland-agent-*'
  find "$T/tmp" "$T/databases" -mindepth 1 -maxdepth 1
  grep VIOLATION "$EVENTS"
}
check_clean() { check "$1: nothing is left" "" "$(leftovers)"; }
summary() { awk '/^  group /{on=1; next} /^patrol:/{on=0} on && NF {print $1 "=" $3 ($4 ~ /run/ ? "-run" : "")}' "$OUT" | paste -sd' '; }

# --- Arguments --------------------------------------------------------------------
for value in 0 4 x 1.5 ''; do
  run linux --jobs "$value" auth
  check "--jobs '$value' is refused" 2 "$rc"
  check_has "--jobs '$value': message" "--jobs needs a number from 1 to 3 (got '$value')"
done
run linux auth --jobs
check "--jobs without a value is refused" 2 "$rc"
for platform in web all; do
  run "$platform" --jobs 2 auth
  check "$platform --jobs 2 is refused" 2 "$rc"
  check_has "$platform --jobs 2: message" "only works on linux"
done
for args in "--jobs 2 auth catalog" "auth --jobs 2 catalog" "auth catalog --jobs 2"; do
  # shellcheck disable=SC2086 # a list of arguments
  run linux $args
  check "linux $args" "0 2" "$rc $(events '^up ')"
done
check_clean "after a run that passed"

# --- One job is the serial run ------------------------------------------------------
run linux auth catalog
check "serial run passes" 0 "$rc"
sed -E 's/in [0-9]+s/in Ns/' "$OUT" > "$T/serial"
run linux --jobs 1 auth catalog
check "--jobs 1 prints the same as no --jobs" "$(cat "$T/serial")" "$(sed -E 's/in [0-9]+s/in Ns/' "$OUT")"
check "--jobs 1 uses no worker and the default port" "0 2" "$(events '^up') $(events 'port=none')"

# --- The queue ----------------------------------------------------------------------
run linux --jobs 3
check "all the groups run once" "0 auth catalog customers_base new_order_core photos" \
  "$rc $(sed -n 's/^end //p' "$EVENTS" | sort | paste -sd' ')"
check "the files of a group stay together" 5 "$(events 'files=2$')"
check "each worker has its own port, KWin and data folder" "3 3 3" \
  "$(for field in 4 3 5; do awk -v f="$field" '/^start/{print $f}' "$EVENTS" | sort -u | wc -l; done | paste -sd' ')"
check "the logs are in the checkout that was asked" "5" \
  "$(find "$FRONT"/build/patrol/w[123] -name 'linux-*.log' | wc -l)"
check_has "prints the result of each test" "✅ photos_test.dart"
check_has "prints the total" "5 of 5 groups passed"
check_clean "after --jobs 3"
run linux --jobs 3 auth catalog
check "no more workers than groups" "0 2" "$rc $(events '^up ')"
(
  cd "$FRONT" && WINDOW=1920x1400 timeout 60 python3 scripts/patrol/run_jobs.py 1 \
    auth=patrol_test/auth/one_test.dart photos=patrol_test/photos/one_test.dart \
    unlisted=patrol_test/unlisted/one_test.dart new_order_core=patrol_test/new_order_core/one_test.dart
) > "$OUT" 2>&1
check "unknown group first, then from the slowest to the fastest" \
  "2 unlisted=not-run new_order_core=passed photos=passed auth=passed" "$? $(summary)"

# --- The copy -----------------------------------------------------------------------
copy="$T/cache/workshop-patrol/workers/w1"
echo old > "$FRONT/lib/removed.dart"
echo secret > "$FRONT/.env"
run linux --jobs 2 auth
mkdir -p "$copy/build" && touch "$copy/build/incremental"
rm "$FRONT/lib/removed.dart"
# Same size and time as the file that the copy has.
echo 'a1' > "$FRONT/lib/edited.dart" && touch -d @1000000000 "$FRONT/lib/edited.dart"
run linux --jobs 2 auth
echo 'a2' > "$FRONT/lib/edited.dart" && touch -d @1000000000 "$FRONT/lib/edited.dart"
run linux --jobs 2 auth
check "the copy has the edited file, not the removed or the ignored one, and its build" \
  "a2 edited.dart incremental" \
  "$(cat "$copy/lib/edited.dart") $(ls "$copy/lib") $(cd "$copy/build" && ls incremental)$(ls "$copy/.env" 2> /dev/null)"

mkdir -p "$copy/build/linux" && touch "$copy/build/linux/old-object"
: > "$FRONT/lib/same.dart"
run linux --jobs 2 auth
touch -d '1 hour ago' "$copy/build/linux/old-object" "$copy/lib/same.dart"
echo 'a3' > "$FRONT/lib/edited.dart"
touch -d yesterday "$FRONT"/lib/{edited,same}.dart
run linux --jobs 2 auth
newer() { [[ "$copy/lib/$1" -nt "$copy/build/linux/old-object" ]] && echo new || echo old; }
check "a changed file is newer than the last build, an equal one keeps its time" \
  "a3 new old" "$(cat "$copy/lib/edited.dart") $(newer edited.dart) $(newer same.dart)"

echo 'uuid 2' > "$FRONT/pubspec.lock" && touch -d yesterday "$FRONT/pubspec.lock"
run linux --jobs 2 auth catalog
check "each copy resolves the dependencies of the lock" "0 uuid 2 2" \
  "$rc $(cat "$copy/.dart_tool/resolved") $(events '^flutter pub get --enforce-lockfile --offline in w[12]$')"
run STUB_NOT_CACHED=1 linux --jobs 2 auth
check "a package that is not in the cache is downloaded" "0 1" \
  "$rc $(events '^flutter pub get --enforce-lockfile in w1$')"
check "the dependencies of the checkout are left alone" no \
  "$([[ -e "$FRONT/.dart_tool" ]] && echo yes || echo no)"
check "the same native plugins keep the native build" yes \
  "$([[ -e "$copy/build/linux/old-object" ]] && echo yes)"
echo two > "$T/plugins"
run linux --jobs 2 auth
check "other native plugins drop the native build, and only that" "no incremental" \
  "$([[ -e "$copy/build/linux/old-object" ]] && echo yes || echo no) $(cd "$copy/build" && ls incremental)"
run STUB_FAIL_PUB=w1 linux --jobs 2 auth catalog
check "pub get fails: the worker does not start" "0 0 2" "$rc $(events '^up w1') $(events '^end ')"
check_has "pub get fails: message" "worker 1 did not start: flutter pub get failed"
rm "$copy/build/patrol-native-plugins.json"
run linux --jobs 2 auth
check "a copy of unknown origin is not used" "0 no" \
  "$rc $([[ -e "$copy/build/incremental" ]] && echo yes || echo no)"

# --- Which API ------------------------------------------------------------------------
run linux --jobs 2 auth
check_has "API: the stack default" "patrol: API $T/api @"
printf 'dir\nx\n%s\nsha\n' "$T/open-api" > "$STACK/.runs/api.source"
echo $$ > "$STACK/.runs/api.pid"
run linux --jobs 2 auth
check_has "API: the one of the open stack" "patrol: API $T/open-api @"
check "API: the worker gets it" 1 "$(events "^up w1 api=$T/open-api")"
run API_DIR="$T/api" linux --jobs 2 auth
check_has "API: API_DIR wins" "patrol: API $T/api @"
echo 99999999 > "$STACK/.runs/api.pid"
run linux --jobs 2 auth
check_has "API: a stack that is down does not count" "patrol: API $T/api @"

# --- Results ------------------------------------------------------------------------------
run STUB_FAIL=auth linux --jobs 2
check "a failure does not stop the others" "1 4" "$rc $(events '^end ')"
run STUB_DIE=photos linux --jobs 2
check "run.sh killed: not run, and the others go on" "2 4 1" \
  "$rc $(events '^end ') $(events '^start photos')"
check_has "run.sh killed: message" "photos: could not run on worker"
check_clean "after a worker that died"
run STUB_KILL_API=new_order_core linux --jobs 2
check "API down: not run instead of failed, and the others go on" "2 4 1" \
  "$rc $(events '^end ') $(events '^start new_order_core')"
run STUB_KILL_KWIN=photos linux --jobs 2
check "KWin down: not run, and the others go on" "2 4 1" \
  "$rc $(events '^end ') $(events '^start photos')"
check_has "KWin down: message" "which is down: its KWin stopped"
run STUB_WAHA_STATE=photos linux --jobs 2
check "WhatsApp left on: not run, and the others go on" "2 4 1" \
  "$rc $(events '^end ') $(events '^start photos')"
check_has "WhatsApp left on: message" "which is down: waha-group.sh down did not finish"
run STUB_DIE=photos STUB_FAIL=auth linux --jobs 2
check "a failure and a group that did not run" 2 "$rc"
run STUB_DIE="new_order_core catalog" linux --jobs 2
check "no worker left: the pending groups did not run" "2 0 2" \
  "$rc $(events '^end ') $(events '^start ')"
check "no worker left: all the groups are in the summary" 5 "$(summary | grep -o not-run | wc -l)"
run STUB_FAIL_UP=1 linux --jobs 2
check "a worker that does not start: the other one runs all" "0 5" "$rc $(events '^end ')"
check_has "a worker that does not start: message" "worker 1 did not start"
run STUB_FAIL_UP=all linux --jobs 2
check "no worker starts" 2 "$rc"
touch "$T/fail-down-w1"
run linux --jobs 2 auth catalog
check "down runs again when it fails" "0 2 1" "$rc $(events '^down w1') $(events '^down w2')"

run STUB_FAIL_DOWN=1 linux --jobs 2 auth catalog
check "down fails twice: 2, even with all the groups passed" "2 2 2" \
  "$rc $(events '^end ') $(events '^down w1')"
check_has "down fails twice: message" "could not clean up worker 1"
run linux --jobs 2 auth
check "the next run cleans up what was left" "0 down w1" \
  "$rc $(grep -E '^(up|down)' "$EVENTS" | head -n1 | cut -d' ' -f1,2)"
check_clean "after down failed twice"
mkdir -p "$FRONT"/build/patrol/w3 && touch "$FRONT"/build/patrol/{linux-auth.log,w3/old.log}
run linux --jobs 2 auth
check "the logs of a serial run stay, those of the last parallel run do not" \
  "linux-auth.log w1" "$(cd "$FRONT/build/patrol" && ls -d linux-auth.log w* | paste -sd' ')"

# --- Errors of the runner itself ---------------------------------------------------------
cat > "$T/broken.py" <<'PY'
import os, sys, threading, time
sys.path.insert(0, "scripts/patrol")
sys.dont_write_bytecode = True
import run_jobs
sleep = time.sleep
def broken_sleep(seconds):
    running = "start auth" in open(os.environ["EVENTS"]).read()
    if running and threading.current_thread() is threading.main_thread():
        time.sleep = sleep
        raise RuntimeError("on purpose")
    sleep(seconds)
time.sleep = broken_sleep
run_jobs.main()
PY
: > "$EVENTS"
(cd "$FRONT" && STUB_HANG=auth WINDOW=1920x1400 timeout 60 python3 "$T/broken.py" 1 \
  auth=patrol_test/auth/one_test.dart) > "$OUT" 2>&1
check "an internal error is 2, and it cleans up" "2 1" "$? $(events '^down w1')"
check_has "an internal error: message" "patrol: internal error"
check_clean "an internal error"

# A process has no environment in the middle of an exec.
(cd "$FRONT" && python3 - <<'PY') > "$OUT" 2>&1
import subprocess, sys
sys.path.insert(0, "scripts/patrol")
sys.dont_write_bytecode = True
import run_jobs
process = subprocess.Popen(["sleep", "300"])
scans = iter([[], [process.pid], [], []])
run_jobs.worker_pids = lambda *_: next(scans)
run_jobs.stop_processes(1, "/nowhere")
alive = process.poll() is None
process.kill()
sys.exit(alive)
PY
check "one empty scan is not the end of the processes" 0 "$?"

# --- The state in the lock file ------------------------------------------------------------
lock="$T/run/workshop-patrol-jobs.lock"
mkdir -p "$T/precious" "$T/tmp/precious" "$T/tmp/patrol-jobs.0123abcd"
for state in \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/precious\", \"workers\": []}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/precious\", \"workers\": [1]}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/tmp/precious\", \"workers\": [1]}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/tmp/patrol-jobs.0123abcd/../precious\", \"workers\": [1]}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/tmp/patrol-jobs.0123abcd\", \"workers\": []}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/tmp/patrol-jobs.0123abcd\", \"workers\": [4]}" \
  "{\"stack\": \"$STACK\", \"tmp\": \"$T/tmp/patrol-jobs.0123abcd\", \"workers\": [\"1\"]}" \
  "{\"stack\": 1, \"tmp\": \"$T/tmp/patrol-jobs.0123abcd\", \"workers\": [1]}" \
  "{\"stack\": \"$STACK\", \"tmp\": null, \"workers\": [1]}" \
  '{"tmp": "/x"}' '[1]' '{}' 'null' '{"stack": "/x", "tm'; do
  printf '%s' "$state" > "$lock"
  run linux --jobs 2 auth
  check "invalid state $state: warns, deletes nothing and is gone" "0 1 0 3" \
    "$rc $(grep -c 'does not describe a run' "$OUT") $(wc -c < "$lock") $(ls -d "$T/precious" "$T/tmp/precious" "$T/tmp/patrol-jobs.0123abcd" | wc -l)"
done
rmdir "$T/precious" "$T/tmp/precious" "$T/tmp/patrol-jobs.0123abcd"
printf '\xff\xfe' > "$lock"
run linux --jobs 2 auth
check "a lock file that is not text: warns and is gone" "0 1 0" \
  "$rc $(grep -c 'does not describe a run' "$OUT") $(wc -c < "$lock")"
mkdir -p "$T/other-tmp/patrol-jobs.0123abcd"
printf '%s' "{\"stack\": \"$STACK\", \"tmp\": \"$T/other-tmp/patrol-jobs.0123abcd\", \"workers\": [3]}" > "$lock"
run linux --jobs 2 auth
check "cleans up a killed run that had another TMPDIR" "0 1 0" \
  "$rc $(events '^down w3') $(ls "$T/other-tmp" | wc -l)"

# --- Checks before the run ------------------------------------------------------------------
run STUB_DB_DOWN=1 linux --jobs 2
check "database down" "2 0" "$rc $(events .)"
check_has "database down: message" "db-up.sh"
printf 'MemAvailable: %s kB\n' $((7 * 1024 * 1024)) > "$T/low"
run PATROL_MEMINFO="$T/low" linux --jobs 3
check "not enough memory" "2 0" "$rc $(events .)"
check_has "not enough memory: message" "there are 7.0 GB: 2 would fit"
run PATROL_MEMINFO="$T/low" linux --jobs 3 auth catalog
check "memory counts only the workers that are needed" 0 "$rc"
run PATROL_MEMINFO="$T/low" PATROL_SKIP_MEMORY_CHECK=1 linux --jobs 3
check "the memory check can be skipped" 0 "$rc"

# --- One parallel run at a time ----------------------------------------------------------------
start STUB_HANG=auth linux --jobs 2 auth photos
wait_for event '^start auth'
cp "$EVENTS" "$T/first-events"
timeout 20 bash "$RUN" linux --jobs 2 photos > "$T/second" 2>&1
check "the second run is refused" "2 1" "$? $(grep -c 'another --jobs run is in progress' "$T/second")"
check "the second run does not touch the logs of the first" yes \
  "$([[ -e "$FRONT/build/patrol/w1/worker.log" ]] && echo yes)"

# --- Interruptions -----------------------------------------------------------------------------
kill -INT -- "-$pid"
wait "$pid"
check "INT to the group, started with &" "130 1 1" "$? $(events '^down w1') $(events '^down w2')"
check_clean "INT"
kill -0 "$(cat "$T/adb.pid")"
check "the adb daemon is left alone" 0 "$?"
run linux --jobs 2 auth
check "the adb daemon does not hold the lock" 0 "$rc"

start STUB_HANG=auth STUB_DOWN_SECONDS=1 linux --jobs 2 auth photos
wait_for event '^start auth'
kill -INT -- "-$pid"
wait_for event '^down'
kill -INT -- "-$pid"
sleep 0.3
kill -TERM -- "-$pid"
wait "$pid"
check "a second signal does not stop the cleanup" 130 "$?"
check_clean "INT twice"

start STUB_UP_SECONDS=300 linux --jobs 3
wait_for test -e "$T/databases/w3" -a -e "$T/databases/w1" -a -e "$T/databases/w2"
kill -TERM -- "-$pid"
wait "$pid"
check "TERM while the stacks start" "143 3 0" "$? $(events '^down ') $(events '^start ')"
check_clean "TERM during up"

start STUB_HANG=auth linux --jobs 2 auth photos
wait_for event '^start auth'
kill -HUP "$pid"
wait "$pid"
check "HUP only to the runner" 129 "$?"
check_clean "HUP"

: > "$EVENTS"
STUB_TEST_SECONDS=2 setsid env --ignore-signal=HUP bash "$RUN" linux --jobs 2 auth photos > "$OUT" 2>&1 &
pid=$!
wait_for event '^start auth'
kill -HUP "$pid"
wait "$pid"
check "HUP under nohup" "0 2" "$? $(events '^end ')"

: > "$EVENTS"
STUB_HANG=auth setsid env --default-signal=INT bash -c \
  'bash "$1" linux --jobs 2 auth photos 2>&1 | tee "$2"; echo "${PIPESTATUS[0]}" > "$3"' \
  _ "$RUN" "$OUT" "$T/code" &
pid=$!
wait_for event '^start auth'
kill -INT -- "-$pid"
wait "$pid" 2> /dev/null
wait_for event '^down w1'
runner_gone() { [[ -z "$(test_pids)" ]]; }
wait_for runner_gone
check_clean "INT to a run with | tee"

: > "$EVENTS"
(STUB_HANG=auth bash "$RUN" linux --jobs 2 auth photos; echo $? > "$T/code") 2>&1 | head -n1 > "$OUT"
check "the reader of the output is gone" 141 "$(cat "$T/code")"
check_clean "the reader is gone"

# --- After kill -9 ---------------------------------------------------------------------------------
# Not ours: the KWin and another process of somebody else's run.
other_socket=wayland-agent-1920x1400-patrol-jobs.other-w1
env -u PATROL_JOBS_TEST "$T/bin/kwin_wayland" --virtual --socket "$other_socket" &
other_kwin=$!
env -u PATROL_JOBS_TEST PATROL_WORKER_TMP="$T/tmp/patrol-jobs.other/w1" sleep 300 &
other_run=$!
start STUB_HANG="auth photos" linux --jobs 2 auth photos
wait_for event '^start auth'
wait_for event '^start photos'
kill -KILL "$pid"
wait "$pid" 2> /dev/null
check "kill -9 leaves processes behind" yes "$([[ -n "$(test_pids)" ]] && echo yes)"
run linux --jobs 1 customers_base
check "the serial run does not care" 0 "$rc"
run linux --jobs 2 auth photos
check "the next run cleans up and passes" "0 down w1" \
  "$rc $(grep -E '^(up|down)' "$EVENTS" | head -n1 | cut -d' ' -f1,2)"
check_has "the next run says so" "cleaning up after a run that did not finish"
kill -0 "$other_kwin" "$other_run" 2> /dev/null
check "the processes of others are alive" 0 "$?"
kill -KILL "$other_kwin" "$other_run"
wait "$other_kwin" "$other_run" 2> /dev/null
rm -f "$T/run/$other_socket"
check_clean "after kill -9 and another run"

if ((fails > 0)); then
  echo "test-jobs.sh: $fails failure(s)"
  exit 1
fi
echo "test-jobs.sh: OK"
