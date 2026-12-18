#!/usr/bin/env bash
set -euo pipefail

# Runs patrol_test/ on Linux desktop and/or on the web, headless, against the
# API of the workshop-e2e-stack stack (db-up.sh, api-start.sh and proxy-start.sh must
# be up; web-start.sh is not needed).
#
#   bash scripts/patrol/run.sh [linux|web|all] [--jobs N] \
#     [<group>|patrol_test/<group>/<file>...]
#   bash scripts/patrol/run.sh android [run_android.sh flags and files]
#
# A group is a folder of patrol_test/ (customers_base, new_order_core,
# warranty_delivery, ...) and maps to an workshop-e2e-stack scenario seed: the tests
# change the data they use. Each group resets the database, seeds and builds
# the app again. With no group, runs them all. The commercial_whatsapp group
# runs between `waha-group.sh up` and `down`: the API restarts twice.
#
# --jobs N (1 to 3, default 1, Linux only): runs up to N groups at a time. Each
# worker has its own copy of this checkout, KWin and stack (API, proxy, database
# and bucket, from workshop-e2e-stack/scripts/worker.sh), so only db-up.sh must be
# up; the stack that is already open is not used. See run_jobs.py.
#
# Env: E2E_DIR  workshop-e2e-stack checkout (default: next to this repository)
#      FLUTTER  flutter binary (default: fvm 3.47.9, else the one on PATH)
#      WINDOW   window/viewport <width>x<height> (default 1920x1400)
#      API_DIR  with --jobs: API checkout to test (default: the one the open
#               stack runs, else the workshop-e2e-stack default)
#      PATROL_SKIP_MEMORY_CHECK=1  with --jobs: do not require 3 GB per worker
# Internal, set by run_jobs.py for each worker:
#      PATROL_OUT_DIR          where the logs go (default build/patrol)
#      PATROL_APP_SERVER_PORT  port of the app under test (default: Patrol's)
#      KWIN_SOCKET_SUFFIX      keeps the KWin of each worker apart
# Logs and the Playwright report: build/patrol/ (build/patrol/w<k>/ with --jobs).
# Exit status: 0 all passed, 1 a test failed, 2 could not run.
PATROL_CLI_VERSION=5.0.0-dev.2

die() { echo "patrol: $*" >&2; exit 2; }

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
E2E_DIR="$(cd "${E2E_DIR:-../workshop-e2e-stack}" 2>/dev/null && pwd)" ||
  die "workshop-e2e-stack not found; set E2E_DIR"
FLUTTER="${FLUTTER:-$HOME/fvm/versions/3.47.9/bin/flutter}"
[[ -x "$FLUTTER" ]] || FLUTTER="$(command -v flutter)" || die "flutter not found"
PATH="$(dirname "$FLUTTER"):$PATH"
export PATH PATROL_ANALYTICS_ENABLED=false
WINDOW="${WINDOW:-1920x1400}"
[[ "$WINDOW" =~ ^([0-9]+)x([0-9]+)$ ]] || die "WINDOW must be <width>x<height>"
WIDTH="${BASH_REMATCH[1]}" HEIGHT="${BASH_REMATCH[2]}"

case "${1:-all}" in
  # Native Android suite (patrol_test_android/): its own runner and stack.
  android) shift; exec bash scripts/patrol/run_android.sh "$@" ;;
  linux | web) platforms=("$1") ;;
  all) platforms=(linux web) ;;
  *) die "unknown platform '$1' (linux, web, all or android)" ;;
esac

jobs=1
args=()
shift $(($# > 0))
while (($# > 0)); do
  case "$1" in
    --jobs)
      [[ "${2:-}" =~ ^[1-3]$ ]] || die "--jobs needs a number from 1 to 3 (got '${2:-}')"
      jobs="$2"
      shift 2
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done
((jobs == 1)) || [[ "${platforms[*]}" == linux ]] ||
  die "--jobs $jobs only works on linux: the web port is fixed by the API CORS"

# Seed scripts (workshop-e2e-stack/db/scenarios) and the files they write in RUNS_DIR.
group_scenarios() {
  case "$1" in
    customers_base | auth) echo none ;;
    new_order_core | new_order_search) echo onda2_lote_a ;;
    revisions) echo onda2_lote_b ;;
    warranty_delivery) echo onda2_lote_c ;;
    # Halves of a group, as in run-suite.sh: each one reseeds, so a test of
    # one half does not see what the other wrote.
    closed_orders_readonly | closed_orders_actions) echo onda2_lote_d ;;
    duplicates_merge) echo onda2_lote_e ;;
    orders_dashboard) echo onda2_lote_f ;;
    customers_cnpj) echo w2f2_cnpj ;;
    catalog) echo f28_catalogo_duplicatas ;;
    # WhatsApp connected (commercial_whatsapp: the API restarts with the Fake
    # WAHA) or not (commercial_offline).
    commercial_whatsapp | commercial_offline) echo works17_operacao_comercial ;;
    # The merge fault needs duplicates_merge and the atomic fault needs
    # new_order_core. duplicates_merge comes first because its snapshot restore
    # replaces the seeded database; new_order_core then adds Gabi on top of it.
    faults) echo "onda2_lote_e onda2_lote_a" ;;
    photos) echo f2_fotos_os ;;
    # Label scan (A1): the purificador in the catalog, or not (no match).
    label_scan) echo a1_leitura_etiqueta ;;
    label_scan_new | label_scan_blurry | label_scan_empty | label_scan_partial)
      echo a1_leitura_etiqueta_sem_catalogo
      ;;
    *) return 1 ;;
  esac
}

group_env_files() {
  case "$1" in
    customers_base | auth) ;;
    new_order_core | new_order_search) echo scenario-lote_a.env ;;
    revisions) echo scenario-lote_b.env ;;
    warranty_delivery) echo scenario-lote_c.env ;;
    closed_orders_readonly | closed_orders_actions) echo scenario-lote_d.env ;;
    duplicates_merge) echo scenario-lote_e.env ;;
    orders_dashboard) echo scenario-lote_f.env ;;
    customers_cnpj) echo scenario-w2f2_cnpj.env ;;
    catalog) echo scenario-catalogo.env ;;
    commercial_whatsapp | commercial_offline) echo scenario-operacao-comercial.env ;;
    faults) echo "scenario-lote_e.env scenario-lote_a.env" ;;
    photos) echo scenario-fotos.env ;;
    label_scan*) echo scenario-label_scan.env ;;
    *) return 1 ;;
  esac
}

# Fixture of the API FakeLabelExtractor the fake label camera captures
# (WORKSHOP_FAKE_LABEL_FIXTURE, a build-time define: one per group). Empty: the
# group does not scan labels and the app keeps the real camera.
group_label_fixture() {
  case "$1" in
    label_scan) echo FULL ;;
    label_scan_new) echo LOW_CONFIDENCE ;;
    label_scan_blurry) echo BLURRY ;;
    label_scan_empty) echo EMPTY ;;
    label_scan_partial) echo PARTIAL ;;
  esac
}

# Groups to run and, for each one, the files (all of the folder by default).
groups=()
declare -A group_files=()
add() { # <group> <file>
  [[ -n "${group_files[$1]+set}" ]] || { groups+=("$1"); group_files[$1]=""; }
  group_files[$1]+="$2 "
}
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
  group_scenarios "$group" > /dev/null || die "unknown group '$group'"
  if [[ "$arg" == */* ]]; then
    [[ -f "patrol_test/$arg" ]] || die "patrol_test/$arg not found"
    add "$group" "patrol_test/$arg"
  else
    for file in patrol_test/"$group"/*_test.dart; do add "$group" "$file"; done
  fi
done

out="${PATROL_OUT_DIR:-$PWD/build/patrol}"
mkdir -p "$out"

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

if ((jobs > 1)); then
  export E2E_DIR FLUTTER WINDOW
  units=()
  for group in "${groups[@]}"; do units+=("$group=${group_files[$group]% }"); done
  exec python3 scripts/patrol/run_jobs.py "$jobs" "${units[@]}"
fi

tmp="$(mktemp -d)" # holds the E2E API key and what the tests write
# The photo download test saves to Downloads: point it to a temporary folder
# instead of the user's real ~/Downloads (xdg-user-dir reads user-dirs.dirs).
downloads_dir="$tmp/downloads"
mkdir -p "$tmp/xdg-config" "$downloads_dir"
printf 'XDG_DOWNLOAD_DIR="%s"\n' "$downloads_dir" \
  > "$tmp/xdg-config/user-dirs.dirs"
kwin_pid=""
waha_up=""
waha_down() {
  [[ -n "$waha_up" ]] || return 0
  waha_up=""
  local skip_reboot="${E2E_WAHA_SKIP_TEARDOWN_REBOOT:-0}"
  if [[ "$skip_reboot" == "1" && ( "${#groups[@]}" -gt 1 || "${#platforms[@]}" -gt 1 ) ]]; then
    echo "patrol: ignoring E2E_WAHA_SKIP_TEARDOWN_REBOOT=1 because multiple groups/platforms are running" >&2
    skip_reboot=0
  fi
  E2E_WAHA_SKIP_TEARDOWN_REBOOT="$skip_reboot" bash "$E2E_DIR/scripts/waha-group.sh" down >> "$out/waha.log" 2>&1 || {
    echo "patrol: waha-group.sh down failed; run it again (see $out/waha.log)" >&2
    return 1
  }
}
cleanup() {
  waha_down || true
  bash "$E2E_DIR/scripts/proxy-mode.sh" pass > /dev/null 2>&1 || true
  # The generated bundles are not formatted and would fail `dart format`.
  rm -rf "$tmp" test_bundle.dart patrol_test/test_bundle.dart
  [[ -z "$kwin_pid" ]] || kill "$kwin_pid" 2>/dev/null || true
}
trap cleanup EXIT

# Resets and seeds the database for [group] and writes the --dart-define file:
# the API, the key and the scenario values the tests read through Scenario.
seed() {
  local group="$1" group_scenarios_list group_env_list
  local -a scenarios=() env_files=()
  group_scenarios_list="$(group_scenarios "$group")"
  read -r -a scenarios <<< "$group_scenarios_list"
  group_env_list="$(group_env_files "$group")"
  read -r -a env_files <<< "$group_env_list"
  (
    bash "$E2E_DIR/scripts/proxy-mode.sh" pass || exit 1
    bash "$E2E_DIR/scripts/db-seed.sh" --reset || exit 1
    for scenario in "${scenarios[@]}"; do
      [[ "$scenario" == none ]] ||
        bash "$E2E_DIR/db/scenarios/$scenario.sh" || exit 1
    done
  ) > "$out/seed-$group.log" 2>&1 ||
    die "could not seed $group (is the stack up?); see $out/seed-$group.log"

  (
    # shellcheck disable=SC1091
    source "$E2E_DIR/scripts/lib.sh"
    env_file="$tmp/env-$group"
    : > "$env_file"
    for name in "${env_files[@]}"; do
      [[ -n "$name" ]] || continue
      cat "$RUNS_DIR/$name" >> "$env_file"
    done
    printf '%s\n' "BASE_URL=http://127.0.0.1:$E2E_PROXY_PORT" \
      STORAGE_NAMESPACE=patrol RESET_STORAGE=true \
      "PROXY_MODE_FILE=$RUNS_DIR/proxy.mode" \
      > "$tmp/defines.env"
    # auth tests the initial setup: no DEV_API_KEY, only the setup screen.
    [[ "$group" == auth ]] || printf '%s\n' "DEV_API_KEY=$E2E_ADMIN_API_KEY" >> "$tmp/defines.env"
    fixture="$(group_label_fixture "$group")"
    [[ -z "$fixture" ]] || printf '%s\n' WORKSHOP_FAKE_LABEL_CAMERA=true \
      "WORKSHOP_FAKE_LABEL_FIXTURE=$fixture" >> "$tmp/defines.env"
    printf '%s' "$env_file" > "$tmp/env_file"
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
  local defines="$tmp/defines-linux.env"
  local socket="wayland-agent-$WINDOW${KWIN_SOCKET_SUFFIX:-}"
  local -a port_arg=()
  [[ -z "${PATROL_APP_SERVER_PORT:-}" ]] || port_arg=(--app-server-port "$PATROL_APP_SERVER_PORT")
  # In-memory secure storage: tests never touch the developer's keyring.
  {
    cat "$tmp/defines.env"
    printf '%s\n' 'SECURE_STORAGE=memory'
  } > "$defines"
  # shellcheck source=./headless_kwin.sh
  source scripts/patrol/headless_kwin.sh
  if [[ ! -S "$runtime/$socket" ]]; then
    start_headless_kwin "$WINDOW" "$tmp" || die "headless KWin did not start"
    kwin_pid="$(cat "$tmp/kwin.pid")"
  fi
  env -u DISPLAY WAYLAND_DISPLAY="$socket" GDK_BACKEND=wayland \
    XDG_CONFIG_HOME="$tmp/xdg-config" \
    WORKSHOP_WINDOW_SIZE="$WINDOW" \
    dart "$cli" test --device linux "${port_arg[@]}" "$@" --dart-define-from-file="$defines"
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
    if [[ "$platform" == web && "$group" == faults ]]; then
      echo "web $group: SKIPPED (failure proxy mode is Linux-only; proxy_mode_web.dart throws UnsupportedError)" >&2
      continue
    fi
    if [[ "$group" == commercial_whatsapp ]]; then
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
    waha_down || status=1
  done
done
exit "$status"
