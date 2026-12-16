#!/usr/bin/env bash
set -euo pipefail

# Runs patrol_test/ on Linux desktop and/or on the web, headless, against the
# API of the workshop-e2e-stack stack (db-up.sh, api-start.sh and proxy-start.sh must
# be up; web-start.sh is not needed).
#
#   bash scripts/patrol/run.sh [linux|web|all] [<group>|patrol_test/<group>/<file>...]
#
# A group is a folder of patrol_test/ (customers_base, new_order_core,
# warranty_delivery, ...) and maps to an workshop-e2e-stack scenario seed: the tests
# change the data they use. Each group resets the database, seeds and builds
# the app again. With no group, runs them all. The commercial_whatsapp group
# runs between `waha-group.sh up` and `down`: the API restarts twice.
#
# Env: E2E_DIR  workshop-e2e-stack checkout (default: next to this repository)
#      FLUTTER  flutter binary (default: fvm 3.47.9, else the one on PATH)
#      WINDOW   window/viewport <width>x<height> (default 1920x1400)
# Logs and the Playwright report: build/patrol/.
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
  linux | web) platforms=("$1") ;;
  all) platforms=(linux web) ;;
  *) die "unknown platform '$1' (linux, web or all)" ;;
esac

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
  group_scenarios "$group" > /dev/null || die "unknown group '$group'"
  if [[ "$arg" == */* ]]; then
    [[ -f "patrol_test/$arg" ]] || die "patrol_test/$arg not found"
    add "$group" "patrol_test/$arg"
  else
    for file in patrol_test/"$group"/*_test.dart; do add "$group" "$file"; done
  fi
done

out="$PWD/build/patrol"
mkdir -p "$out"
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
  bash "$E2E_DIR/scripts/waha-group.sh" down >> "$out/waha.log" 2>&1 || {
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
  # Linux usa o store em memória: runs paralelos não disputam o keyring do dev.
  {
    cat "$tmp/defines.env"
    printf '%s\n' 'SECURE_STORAGE=memory'
  } > "$defines"
  # shellcheck source=../../.agents/skills/flutter-ui-mcp/scripts/headless_kwin.sh
  source .agents/skills/flutter-ui-mcp/scripts/headless_kwin.sh
  if [[ ! -S "$runtime/wayland-agent-$WINDOW" ]]; then
    start_headless_kwin "$WINDOW" "$tmp" || die "headless KWin did not start"
    kwin_pid="$(cat "$tmp/kwin.pid")"
  fi
  env -u DISPLAY WAYLAND_DISPLAY="wayland-agent-$WINDOW" GDK_BACKEND=wayland \
    XDG_CONFIG_HOME="$tmp/xdg-config" \
    WORKSHOP_WINDOW_SIZE="$WINDOW" \
    dart "$cli" test --device linux "$@" --dart-define-from-file="$defines"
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
