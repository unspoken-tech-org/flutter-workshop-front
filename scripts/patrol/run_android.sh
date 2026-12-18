#!/usr/bin/env bash
set -euo pipefail

# Runs the native Android suite patrol_test_android/ (WORKS-172) on an AVD or
# on a device, with the real camera, compression and camera permission (no
# WORKSHOP_FAKE_LABEL_* flag), against the workshop-e2e-stack stack.
#
#   bash scripts/patrol/run_android.sh [--device <serial>] [--allow-uninstall] \
#     [--avd <name>] [--fixture <KEY>] [--reuse-stack] \
#     [patrol_test_android/<file>_test.dart ...]
#
# With no file, runs every *_test.dart of patrol_test_android/.
#
# Brings up what is not up yet and takes down only what it brought up:
#   - the stack (stack-up.sh: Postgres tmpfs, API in label scan mode=fake,
#     S3 and the proxy on :8086), with fixed ports (E2E_USE_PORTLESS=0) because
#     the device reaches them through `adb reverse` (tcp:8086 and tcp:7070);
#     --fixture KEY becomes E2E_LABEL_SCAN_FIXTURE (the API default fixture;
#     the tests still choose one per scan with X-Workshop-Label-Fixture);
#   - the emulator (android-emu.sh up; --avd picks the AVD, default
#     Medium_Phone_API_36.1). --device <serial> uses a device that is already
#     connected and never turns it off.
# A stack already answering on :8086 is someone else's: the runner resets its
# database and proxy mode only with --reuse-stack, otherwise it stops (exit 2).
# On failure, logcat.txt and screen.png go to build/patrol/android-failure/.
#
# The app is built with -P appEnv=e2e: applicationId com.eletroluk.workshop.e2e,
# which Patrol uninstalls and reinstalls, so the PRD and QA apps are never
# touched. With --device, if that package is already installed the runner stops
# (exit 2) unless --allow-uninstall confirms it may be removed.
#
# Env: E2E_DIR  workshop-e2e-stack checkout (default: next to this repository)
#      FLUTTER  flutter binary (default: fvm 3.47.9, else the one on PATH)
#      API_REF  API ref stack-up.sh runs when it brings the stack up
#               (default origin/main). Until WORKS-169 is merged into main,
#               pass API_REF=origin/feature/e2e-android-nativo.
# Logs: build/patrol/android.log. Exit status: 0 passed, 1 failed, 2 could not run.
PATROL_CLI_VERSION=5.0.0-dev.2
PACKAGE_NAME="com.eletroluk.workshop.e2e"
PROXY_PORT=8086
S3_PORT=7070
SUITE=patrol_test_android

die() { echo "patrol-android: $*" >&2; exit 2; }

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
E2E_DIR="$(cd "${E2E_DIR:-../workshop-e2e-stack}" 2>/dev/null && pwd)" ||
  die "workshop-e2e-stack not found; set E2E_DIR"
FLUTTER="${FLUTTER:-$HOME/fvm/versions/3.47.9/bin/flutter}"
[[ -x "$FLUTTER" ]] || FLUTTER="$(command -v flutter)" || die "flutter not found"
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
PATH="$(dirname "$FLUTTER"):$sdk/platform-tools:$PATH"
# ORG_GRADLE_PROJECT_appEnv=e2e is -P appEnv=e2e for the Gradle builds patrol runs.
export PATH PATROL_ANALYTICS_ENABLED=false E2E_USE_PORTLESS=0 ORG_GRADLE_PROJECT_appEnv=e2e \
  E2E_PROXY_PORT="$PROXY_PORT" E2E_S3_PORT="$S3_PORT"

emu_args=()
device=""
allow_uninstall=0
reuse_stack=0
fixture=""
targets=()
while (($# > 0)); do
  case "$1" in
    --device | --avd)
      [[ -n "${2:-}" ]] || die "$1 needs a value"
      emu_args+=("$1" "$2")
      [[ "$1" != --device ]] || device="$2"
      shift 2
      ;;
    --allow-uninstall)
      allow_uninstall=1
      shift
      ;;
    --reuse-stack)
      reuse_stack=1
      shift
      ;;
    --fixture)
      [[ "${2:-}" =~ ^[A-Z_]+$ ]] || die "--fixture needs a key such as FULL (got '${2:-}')"
      fixture="$2"
      shift 2
      ;;
    -h | --help)
      sed -n '4,43p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*) die "unknown flag '$1'" ;;
    *)
      [[ -f "$1" && "$1" == "$SUITE"/*_test.dart ]] || die "$1 is not a $SUITE/*_test.dart file"
      targets+=(--target "$1")
      shift
      ;;
  esac
done
# The Android helpers and seeds live on a newer workshop-e2e-stack ref.
for need in scripts/android-emu.sh db/scenarios/a1_leitura_etiqueta_sem_catalogo.sh \
  db/scenarios/f2_fotos_os.sh; do
  [[ -f "$E2E_DIR/$need" ]] ||
    die "$E2E_DIR/$need is missing; check out a workshop-e2e-stack branch/ref that has the Android runner"
done
# Patrol uninstalls the app under test: never remove one already on a device
# without consent.
if [[ -n "$device" ]] && ((allow_uninstall == 0)) &&
  grep -q '^package:' <<< "$(adb -s "$device" shell pm path "$PACKAGE_NAME" 2> /dev/null)"; then
  die "$PACKAGE_NAME is installed on $device and Patrol uninstalls it (its data is lost); pass --allow-uninstall to confirm"
fi
if ((${#targets[@]} == 0)); then
  for file in "$SUITE"/*_test.dart; do targets+=(--target "$file"); done
fi

out="$PWD/build/patrol"
fail_dir="$out/android-failure"
mkdir -p "$out"
rm -rf "$fail_dir"

cli_cache="${XDG_CACHE_HOME:-$HOME/.cache}/workshop-patrol/$PATROL_CLI_VERSION"
find_cli() { find "$cli_cache/global_packages/patrol_cli/bin" -name '*.snapshot' 2>/dev/null | head -n1; }
cli="$(find_cli)"
if [[ -z "$cli" ]]; then
  if command -v patrol > /dev/null; then
    cli=""
  else
    PUB_CACHE="$cli_cache" dart pub global activate patrol_cli "$PATROL_CLI_VERSION" \
      > "$out/cli-install.log" 2>&1 || die "could not install patrol_cli; see $out/cli-install.log"
    cli="$(find_cli)"
    [[ -n "$cli" ]] || die "patrol_cli snapshot not found in $cli_cache"
  fi
fi
patrol() { if [[ -n "$cli" ]]; then dart "$cli" "$@"; else command patrol "$@"; fi; }

tmp="$(mktemp -d)"
stack_started=""
serial=""
status=2
# shellcheck disable=SC2329 # called by the EXIT trap
cleanup() {
  if [[ -n "$serial" ]]; then
    if ((status != 0)); then
      bash "$E2E_DIR/scripts/android-emu.sh" capture-failure "$serial" "$fail_dir" || true
    fi
    bash "$E2E_DIR/scripts/android-emu.sh" down --serial "$serial" || true
  fi
  if [[ -n "$stack_started" ]]; then
    bash "$E2E_DIR/scripts/stack-down.sh" > "$out/android-stack-down.log" 2>&1 || true
  fi
  # The generated bundles are not formatted and would fail `dart format`.
  rm -rf "$tmp" test_bundle.dart patrol_test/test_bundle.dart "$SUITE/test_bundle.dart"
  # The native test classes patrol generates for the test manifest.
  rm -f android/app/src/androidTest/java/com/eletroluk/workshop/PatrolGeneratedTests*.java
}
trap 'cleanup' EXIT
trap 'exit 130' INT TERM

proxy_up() { curl -s -o /dev/null --max-time 3 "http://127.0.0.1:$PROXY_PORT/" ; }
if proxy_up; then
  ((reuse_stack == 1)) ||
    die "a stack is already up on :$PROXY_PORT (maybe another session's); the runner resets its database and proxy mode, pass --reuse-stack to allow it"
  [[ -z "$fixture" ]] ||
    echo "patrol-android: stack already up; --fixture $fixture ignored (restart it to change the API default)" >&2
  echo "patrol-android: reusing the stack on :$PROXY_PORT" >&2
else
  echo "patrol-android: starting the stack (log: $out/android-stack.log)" >&2
  stack_started=1
  E2E_LABEL_SCAN_FIXTURE="$fixture" bash "$E2E_DIR/scripts/stack-up.sh" \
    --api-branch "${API_REF:-origin/main}" > "$out/android-stack.log" 2>&1 ||
    die "stack-up.sh failed; see $out/android-stack.log"
fi

# Label scan customers without catalog (fill the form) and the order photos.
(
  bash "$E2E_DIR/scripts/proxy-mode.sh" pass &&
    bash "$E2E_DIR/scripts/db-seed.sh" --reset &&
    bash "$E2E_DIR/db/scenarios/a1_leitura_etiqueta_sem_catalogo.sh" &&
    bash "$E2E_DIR/db/scenarios/f2_fotos_os.sh"
) > "$out/android-seed.log" 2>&1 || die "could not seed; see $out/android-seed.log"

defines="$tmp/defines.env"
(
  # shellcheck disable=SC1091
  source "$E2E_DIR/scripts/lib.sh"
  cat "$RUNS_DIR/scenario-label_scan.env" "$RUNS_DIR/scenario-fotos.env" > "$tmp/scenario.env"
  printf '%s\n' "BASE_URL=http://127.0.0.1:$PROXY_PORT" \
    STORAGE_NAMESPACE=patrol RESET_STORAGE=true \
    "DEV_API_KEY=$E2E_ADMIN_API_KEY" > "$defines"
)
# The device reaches the API only through the reversed proxy port.
sed -i -E "s#^(LS_API_URL|PHOTOS_API_URL)=.*#\1=http://127.0.0.1:$PROXY_PORT#" "$tmp/scenario.env"
files=()
for ((i = 1; i < ${#targets[@]}; i += 2)); do files+=("${targets[i]}"); done
python3 scripts/patrol/scenario_defines.py "$tmp/scenario.env" "${files[@]}" >> "$defines" ||
  die "see the message above"
if grep -q '^WORKSHOP_FAKE_' "$defines"; then die "fake label flags must stay off on Android"; fi

emu_out="$(bash "$E2E_DIR/scripts/android-emu.sh" up "${emu_args[@]}")" || die "android-emu.sh up failed"
serial="$(sed -n 's/^ANDROID_SERIAL=//p' <<< "$emu_out" | tail -n1)"
[[ -n "$serial" ]] || die "android-emu.sh up printed no ANDROID_SERIAL"
export ANDROID_SERIAL="$serial"

log="$out/android.log"
start=$SECONDS
status=1
patrol test --device "$serial" --package-name "$PACKAGE_NAME" "${targets[@]}" \
  --dart-define-from-file="$defines" > "$log" 2>&1 < /dev/null && status=0
sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g' "$log" | grep -aE '^\s*(✅|❌|- ).*' || true
echo "android: $([[ $status == 0 ]] && echo passed || echo FAILED) in $((SECONDS - start))s on $serial (log: $log)"
exit "$status"
