#!/usr/bin/env bash
set -euo pipefail

# Runs patrol_test/ on Linux desktop and/or on the web, headless, against the
# API of the e2e-maestro stack (db-up.sh, api-start.sh and proxy-start.sh must
# be up; web-start.sh is not needed).
#
#   bash scripts/patrol/run.sh [linux|web|all] [<group>|patrol_test/<group>/<file>...]
#
# A group is a folder of patrol_test/ (base, lote_a1, lote_c, ...) and has the
# seed of the group of the same name in e2e-maestro/scripts/run-suite.sh: the
# tests change the data they use. Each group resets the database, seeds and
# builds the app again. With no group, runs them all. The ocom group runs
# between `waha-group.sh up` and `down`: the API restarts twice.
#
# Env: E2E_DIR  e2e-maestro checkout (default: next to this repository)
#      FLUTTER  flutter binary (default: fvm 3.47.9, else the one on PATH)
#      WINDOW   window/viewport <width>x<height> (default 1920x1400)
# Logs and the Playwright report: build/patrol/.
# Exit status: 0 all passed, 1 a test failed, 2 could not run.
PATROL_CLI_VERSION=5.0.0-dev.2

die() { echo "patrol: $*" >&2; exit 2; }

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
E2E_DIR="$(cd "${E2E_DIR:-../e2e-maestro}" 2>/dev/null && pwd)" ||
  die "e2e-maestro not found; set E2E_DIR"
FLUTTER="${FLUTTER:-$HOME/fvm/versions/3.47.9/bin/flutter}"
[[ -x "$FLUTTER" ]] || FLUTTER="$(command -v flutter)" || die "flutter not found"
PATH="$(dirname "$FLUTTER"):$PATH"
export PATH PATROL_ANALYTICS_ENABLED=false
WINDOW="${WINDOW:-1920x1400}"
[[ "$WINDOW" =~ ^([0-9]+)x([0-9]+)$ ]] || die "WINDOW must be <width>x<height>"
WIDTH="${BASH_REMATCH[1]}" HEIGHT="${BASH_REMATCH[2]}"

case "${1:-all}" in
  linux | web) platforms=("$1") ;;
  all) platforms=(linux web) ;;
  *) die "unknown platform '$1' (linux, web or all)" ;;
esac

# Seed script (e2e-maestro/db/scenarios) and the file it writes in RUNS_DIR.
group_scenario() {
  case "$1" in
    base) echo none ;;
    lote_[a-f]) echo "onda2_$1 scenario-$1.env" ;;
    # Halves of a group, as in run-suite.sh: each one reseeds, so a test of
    # one half does not see what the other wrote.
    lote_[ad][12]) echo "onda2_${1%?} scenario-${1%?}.env" ;;
    cnpj) echo "w2f2_cnpj scenario-w2f2_cnpj.env" ;;
    cat) echo "f28_catalogo_duplicatas scenario-catalogo.env" ;;
    # WhatsApp connected (ocom: the API restarts with the Fake WAHA) or not.
    ocom | ocomoff) echo "works17_operacao_comercial scenario-operacao-comercial.env" ;;
    *) return 1 ;;
  esac
}

# Groups to run and, for each one, the files (all of the folder by default).
groups=()
declare -A group_files=()
add() { # <group> <file>
  [[ -n "${group_files[$1]+set}" ]] || { groups+=("$1"); group_files[$1]=""; }
  group_files[$1]+="$2 "
}
args=("${@:2}")
if ((${#args[@]} == 0)); then
  for dir in patrol_test/*/; do
    dir="$(basename "$dir")"
    [[ "$dir" != support ]] && args+=("$dir")
  done
fi
for arg in "${args[@]}"; do
  arg="${arg#patrol_test/}"
  arg="${arg%/}"
  group="${arg%%/*}"
  group_scenario "$group" > /dev/null || die "unknown group '$group'"
  if [[ "$arg" == */* ]]; then
    [[ -f "patrol_test/$arg" ]] || die "patrol_test/$arg not found"
    add "$group" "patrol_test/$arg"
  else
    for file in patrol_test/"$group"/*_test.dart; do add "$group" "$file"; done
  fi
done

out="$PWD/build/patrol"
mkdir -p "$out"
tmp="$(mktemp -d)" # holds the E2E API key
kwin_pid=""
waha_up=""
waha_down() {
  [[ -n "$waha_up" ]] || return 0
  waha_up=""
  bash "$E2E_DIR/scripts/waha-group.sh" down >> "$out/waha.log" 2>&1 ||
    echo "patrol: waha-group.sh down failed; run it again (see $out/waha.log)" >&2
}
cleanup() {
  waha_down
  # The generated bundles are not formatted and would fail `dart format`.
  rm -rf "$tmp" test_bundle.dart patrol_test/test_bundle.dart
  [[ -z "$kwin_pid" ]] || kill "$kwin_pid" 2>/dev/null || true
}
trap cleanup EXIT

# The CLI gets its own pub cache: as a dev dependency it would change versions
# the app ships with.
cli_cache="${XDG_CACHE_HOME:-$HOME/.cache}/workshop-patrol/$PATROL_CLI_VERSION"
find_cli() { find "$cli_cache/global_packages/patrol_cli/bin" -name '*.snapshot' 2>/dev/null | head -n1; }
cli="$(find_cli)"
if [[ -z "$cli" ]]; then
  PUB_CACHE="$cli_cache" dart pub global activate patrol_cli "$PATROL_CLI_VERSION" \
    > "$out/cli-install.log" 2>&1 || die "could not install patrol_cli; see $out/cli-install.log"
  cli="$(find_cli)"
  [[ -n "$cli" ]] || die "patrol_cli snapshot not found in $cli_cache"
fi

# Resets and seeds the database for [group] and writes the --dart-define file:
# the API, the key and the scenario values the tests read through Scenario.
seed() {
  local group="$1" scenario env_file
  read -r scenario env_file <<< "$(group_scenario "$group")"
  {
    bash "$E2E_DIR/scripts/proxy-mode.sh" pass &&
      bash "$E2E_DIR/scripts/db-seed.sh" --reset &&
      { [[ "$scenario" == none ]] || bash "$E2E_DIR/db/scenarios/$scenario.sh"; }
  } > "$out/seed-$group.log" 2>&1 ||
    die "could not seed $group (is the stack up?); see $out/seed-$group.log"

  (
    # shellcheck disable=SC1091
    source "$E2E_DIR/scripts/lib.sh"
    printf '%s\n' "BASE_URL=http://127.0.0.1:$E2E_PROXY_PORT" \
      "DEV_API_KEY=$E2E_ADMIN_API_KEY" STORAGE_NAMESPACE=patrol RESET_STORAGE=true \
      > "$tmp/defines.env"
    printf '%s' "${env_file:+$RUNS_DIR/$env_file}" > "$tmp/env_file"
    printf '%s' "$E2E_WEB_PORT" > "$tmp/web_port"
    rm -f "$tmp/web_port_in_use"
    ! port_in_use "$E2E_WEB_PORT" || touch "$tmp/web_port_in_use"
  )
  # shellcheck disable=SC2086 # the file list has no spaces
  python3 scripts/patrol/scenario_defines.py "$(cat "$tmp/env_file")" \
    ${group_files[$group]} >> "$tmp/defines.env" || die "$group: see the message above"
}

run_linux() {
  local runtime="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
  # shellcheck source=../../.agents/skills/flutter-ui-mcp/scripts/headless_kwin.sh
  source .agents/skills/flutter-ui-mcp/scripts/headless_kwin.sh
  if [[ ! -S "$runtime/wayland-agent-$WINDOW" ]]; then
    start_headless_kwin "$WINDOW" "$tmp" || die "headless KWin did not start"
    kwin_pid="$(cat "$tmp/kwin.pid")"
  fi
  env -u DISPLAY WAYLAND_DISPLAY="wayland-agent-$WINDOW" GDK_BACKEND=wayland \
    WORKSHOP_WINDOW_SIZE="$WINDOW" \
    dart "$cli" test --device linux "$@" --dart-define-from-file="$tmp/defines.env"
}

run_web() {
  # The API only accepts the web origin of the stack (CORS).
  local port
  port="$(cat "$tmp/web_port")"
  [[ ! -e "$tmp/web_port_in_use" ]] || { echo "port $port is in use; run web-stop.sh first"; return 1; }
  dart "$cli" test --device chrome "$@" \
    --dart-define-from-file="$tmp/defines.env" \
    --web-headless --web-port "$port" --web-workers 1 \
    --web-viewport "{\"width\": $WIDTH, \"height\": $HEIGHT}" \
    --web-trace retain-on-failure \
    --web-results-dir "$out/web-results" --web-report-dir "$out/web-report"
}

status=0
for platform in "${platforms[@]}"; do
  for group in "${groups[@]}"; do
    if [[ "$group" == ocom ]]; then
      waha_up=1
      bash "$E2E_DIR/scripts/waha-group.sh" up > "$out/waha.log" 2>&1 ||
        die "waha-group.sh up failed; see $out/waha.log"
    fi
    seed "$group"
    targets=()
    for file in ${group_files[$group]}; do targets+=(--target "$file"); done
    log="$out/$platform-$group.log"
    start=$SECONDS
    result=passed
    "run_$platform" "${targets[@]}" > "$log" 2>&1 < /dev/null || { result=FAILED; status=1; }
    sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g' "$log" | grep -aE '^(✅|❌) .*_test\.dart' || true
    echo "$platform $group: $result in $((SECONDS - start))s (log: $log)"
    waha_down
  done
done
exit "$status"
