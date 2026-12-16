#!/usr/bin/env bash
# Seleção de testes Patrol por impacto de diff (WORKS-119, Passo 4).
# Espelha e2e-maestro/scripts/e2e-impactado.sh, adaptado aos grupos de
# patrol_test/ do scripts/patrol/run.sh.
#
# Uso:
#   bash scripts/patrol/impacted.sh --base origin/main
#   bash scripts/patrol/impacted.sh --base origin/main --groups
#   bash scripts/patrol/impacted.sh lib/pages/service_orders/list/x.dart
#   git diff --name-only origin/main...HEAD | bash scripts/patrol/impacted.sh
#   bash scripts/patrol/run.sh linux $(bash scripts/patrol/impacted.sh --base origin/main)
#
# Flags:
#   --base REF        caminhos de `git diff --name-only REF...HEAD` no repo atual
#   --files LISTA     caminhos já prontos (vírgula ou espaço; '-' lê stdin)
#   --stdin           lê caminhos (um por linha) do stdin
#   --groups          relatório legível + linha final com os alvos do run.sh
#   --groups-only     imprime só os alvos, espaço-separados (padrão)
#   -h | --help       mostra esta ajuda
#
# Grupos (ordem canônica = ordem dos diretórios em patrol_test/, a mesma de
# `scripts/patrol/run.sh` sem argumentos): auth base cat cnpj faults fotos
# lote_a1 lote_a2 lote_b lote_c lote_d1 lote_d2 lote_e lote_f ocom ocomoff.
# `lib/**` usa o mesmo mapa do e2e-impactado (A1->lote_a1, ..., G->faults,
# f2->fotos, cnpj/cat/base/ocom/ocomoff preservados); `patrol_test/<grupo>/*`
# mapeia para o próprio grupo; `patrol_test/support/*`, scripts, pubspec, boot,
# lib/core e widgets transversais => matriz completa (fail-safe). Docs/README e
# testes unitários de `test/` não afetam a suíte: fallback `base` (o equivalente
# ao `smoke` do e2e-impactado; saída vazia faria o run.sh rodar a matriz inteira).
#
# Saída 0 = análise concluída (mesmo sem impacto); 2 = erro de uso/ref inválida.
set -euo pipefail

show_usage() {
  awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"
}

die_usage() {
  echo "[impacted] $*" >&2
  show_usage >&2
  exit 2
}

# --- ordem canônica e conjuntos de grupos ----------------------------------------
CANON_GROUPS=(auth base cat cnpj faults fotos lote_a1 lote_a2 lote_b lote_c lote_d1 lote_d2 lote_e lote_f ocom ocomoff)
FULL_MATRIX="auth base cat cnpj faults fotos lote_a1 lote_a2 lote_b lote_c lote_d1 lote_d2 lote_e lote_f ocom ocomoff"
NO_IMPACT_GROUPS="base"

G_ORDER_NEW="lote_a1 lote_a2 cat"
G_ORDER_DETAIL="lote_b lote_c lote_d1 lote_d2"
G_ORDER_ALL="lote_a1 lote_a2 lote_b lote_c lote_d1 lote_d2 lote_f cat"
G_CUSTOMER="base lote_e cnpj"
G_CONTACT="base lote_a1 lote_a2 lote_d1 lote_d2"
G_DEVICE="lote_a1 lote_a2 lote_e"
G_CATALOG="lote_a1 lote_a2 lote_e lote_f cat"
G_PAYMENT="lote_b lote_c lote_d1 lote_d2"
G_WHATSAPP="ocom ocomoff"
G_LIST="lote_f"
G_HOME="lote_f ocom"
G_FAULTS="faults"

# --- caminho normalizado -> grupos ------------------------------------------------
map_path() {
  case "$1" in
    # ===== testes Patrol =====
    patrol_test/support/*) echo ALL ;;
    patrol_test/auth/*) echo "auth" ;;
    patrol_test/base/*) echo "base" ;;
    patrol_test/cat/*) echo "cat" ;;
    patrol_test/cnpj/*) echo "cnpj" ;;
    patrol_test/faults/*) echo "$G_FAULTS" ;;
    patrol_test/fotos/*) echo "fotos" ;;
    patrol_test/lote_a1/*) echo "lote_a1" ;;
    patrol_test/lote_a2/*) echo "lote_a2" ;;
    patrol_test/lote_b/*) echo "lote_b" ;;
    patrol_test/lote_c/*) echo "lote_c" ;;
    patrol_test/lote_d1/*) echo "lote_d1" ;;
    patrol_test/lote_d2/*) echo "lote_d2" ;;
    patrol_test/lote_e/*) echo "lote_e" ;;
    patrol_test/lote_f/*) echo "lote_f" ;;
    patrol_test/ocom/*) echo "ocom" ;;
    patrol_test/ocomoff/*) echo "ocomoff" ;;
    patrol_test/*) echo ALL ;;            # grupo/arquivo desconhecido: fail-safe

    # ===== front (mapa do e2e-impactado adaptado aos grupos do Patrol) =====
    scripts/patrol/*|scripts/*|Makefile) echo ALL ;;
    lib/main.dart|lib/app_route.dart) echo ALL ;;
    lib/core/*) echo ALL ;;
    lib/utils/customer_gender_util.dart) echo "$G_CUSTOMER" ;;
    lib/utils/filter_utils.dart) echo "$G_LIST" ;;
    lib/utils/*) echo ALL ;;
    lib/models/customer/*) echo "$G_CUSTOMER" ;;
    lib/models/customer_device/*) echo "$G_DEVICE" ;;
    lib/models/service_order/*) echo "$G_ORDER_ALL" ;;
    lib/models/whatsapp/*|lib/models/notification_template/*) echo "$G_WHATSAPP" ;;
    lib/models/auth/*) echo ALL ;;
    lib/models/home_table/*|lib/models/device_statistics/*) echo "$G_HOME" ;;
    lib/models/pageable/*) echo "$G_LIST" ;;
    lib/models/colors/*|lib/models/device_brand/*|lib/models/technician/*) echo "$G_CATALOG" ;;
    lib/models/types_brands_models/*|lib/models/device_type.dart) echo "$G_CATALOG" ;;
    lib/models/service_order_photo/*) echo "fotos" ;;
    lib/models/*) echo ALL ;;
    lib/repositories/service_order/*) echo "$G_ORDER_ALL" ;;
    lib/repositories/customer/*) echo "$G_CUSTOMER" ;;
    lib/repositories/customer_device/*) echo "$G_DEVICE" ;;
    lib/repositories/whatsapp/*|lib/repositories/notification_template/*) echo "$G_WHATSAPP" ;;
    lib/repositories/catalog/*) echo "$G_CATALOG" ;;
    lib/repositories/service_order_photo/*) echo "fotos" ;;
    lib/repositories/*) echo ALL ;;
    lib/services/service_order/*) echo "$G_ORDER_ALL" ;;
    lib/services/customer/*) echo "$G_CUSTOMER" ;;
    lib/services/customer_contact/*) echo "$G_CONTACT" ;;
    lib/services/customer_device/*|lib/services/device_data/*) echo "$G_DEVICE" ;;
    lib/services/payment/*) echo "$G_PAYMENT" ;;
    lib/services/whatsapp/*|lib/services/notification_template/*) echo "$G_WHATSAPP" ;;
    lib/services/auth/*) echo ALL ;;
    lib/services/update/*) echo "base" ;;
    lib/services/color/*|lib/services/technician/*|lib/services/types_brands_models/*) echo "$G_CATALOG" ;;
    lib/services/service_order_photo/*) echo "fotos" ;;
    lib/services/*) echo ALL ;;
    lib/pages/service_orders/new_order/*) echo "$G_ORDER_NEW" ;;
    lib/pages/service_orders/details/photos/*) echo "fotos $G_ORDER_DETAIL" ;;
    lib/pages/service_orders/details/*) echo "$G_ORDER_DETAIL" ;;
    lib/pages/service_orders/list/*) echo "$G_LIST" ;;
    lib/pages/service_orders/*) echo "$G_ORDER_ALL" ;;
    lib/pages/customers/customer_register/*) echo "base cnpj lote_a1" ;;
    lib/pages/customers/*) echo "base cnpj lote_e lote_f" ;;
    lib/pages/customer_devices/*) echo "$G_DEVICE" ;;
    lib/pages/home/*) echo "$G_HOME" ;;
    lib/pages/settings/messages/*) echo "$G_WHATSAPP" ;;
    lib/pages/settings/*) echo "base" ;;
    lib/pages/setup/*|lib/pages/splash/*|lib/pages/bootstrap_error/*|lib/pages/config_error/*) echo ALL ;;
    lib/pages/*) echo ALL ;;
    lib/widgets/service_order/*) echo "lote_a1 lote_a2 lote_b lote_c lote_d1 lote_d2" ;;
    lib/widgets/design_system/ws_photo_*.dart) echo "fotos" ;;
    lib/widgets/customer_device/*|lib/widgets/device_details/*) echo "$G_DEVICE" ;;
    lib/widgets/*) echo ALL ;;
    lib/*) echo ALL ;;
    test/*) : ;;
    pubspec.yaml|pubspec.lock|analysis_options.yaml|build.yaml) echo ALL ;;
    web/*|assets/*|android/*|ios/*|linux/*|macos/*|windows/*) echo ALL ;;
    installer/*|.env*|.agents/*|.claude/*) echo ALL ;;
    docs/*|*.md|*.txt|LICENSE|.github/*) : ;;
    *) echo ALL ;;                         # desconhecido: matriz completa (fail-safe)
  esac
}

normalize_path() {
  local p="$1"
  p="${p%$'\r'}"
  p="${p#./}"
  while [[ "$p" == */ ]]; do
    p="${p%/}"
  done
  case "$p" in
    flutter-workshop-front/*) p="${p#flutter-workshop-front/}" ;;
  esac
  printf '%s\n' "$p"
}

# --- estado -----------------------------------------------------------------------
declare -A GROUP_SET=()
declare -A SEEN_PATH=()
PATHS_LABELED=()
CHANGED_N=0
FULL_FLAG=0
FULL_REASON=""

add_groups() {
  local g
  for g in $1; do
    if [[ "$g" == "ALL" ]]; then
      FULL_FLAG=1
    else
      GROUP_SET["$g"]=1
    fi
  done
}

add_path() {
  local raw="$1" p groups
  [[ -n "$raw" ]] || return 0
  p="$(normalize_path "$raw")"
  [[ -n "$p" ]] || return 0
  [[ -z "${SEEN_PATH[$p]:-}" ]] || return 0
  SEEN_PATH["$p"]=1
  CHANGED_N=$((CHANGED_N + 1))
  groups="$(map_path "$p")"
  if [[ "$groups" == "ALL" ]]; then
    FULL_FLAG=1
    [[ -n "$FULL_REASON" ]] || FULL_REASON="$p"
    PATHS_LABELED+=("$p -> matriz completa")
  elif [[ -z "$groups" ]]; then
    PATHS_LABELED+=("$p -> (sem impacto)")
  else
    add_groups "$groups"
    PATHS_LABELED+=("$p -> $groups")
  fi
}

# --- argumentos -------------------------------------------------------------------
BASE_REF=""
REPORT_MODE=0
FILES_LIST=()
INPUT_PROVIDED=0
STDIN_MODE=0
POSITIONAL=()

append_paths() {
  local spec="${1//,/ }" p
  for p in $spec; do
    [[ -n "$p" ]] && FILES_LIST+=("$p")
  done
}

read_stdin_paths() {
  local line
  while IFS= read -r line; do
    line="${line%$'\r'}"
    [[ -n "$line" ]] && FILES_LIST+=("$line")
  done
}

while (( $# )); do
  case "$1" in
    --base)
      [[ $# -ge 2 && -n "$2" ]] || die_usage "--base exige uma ref (ex.: origin/main)."
      BASE_REF="$2"
      INPUT_PROVIDED=1
      shift 2 ;;
    --base=*)
      BASE_REF="${1#--base=}"
      [[ -n "$BASE_REF" ]] || die_usage "--base exige uma ref."
      INPUT_PROVIDED=1
      shift ;;
    --files|--files=*)
      INPUT_PROVIDED=1
      files_spec=""
      if [[ "$1" == "--files" ]]; then
        [[ $# -ge 2 ]] || die_usage "--files exige uma lista (ou '-' para stdin)."
        files_spec="$2"
        shift 2
      else
        files_spec="${1#--files=}"
        shift
      fi
      if [[ "$files_spec" == "-" ]]; then
        STDIN_MODE=1
      else
        append_paths "$files_spec"
      fi ;;
    --stdin)
      STDIN_MODE=1
      INPUT_PROVIDED=1
      shift ;;
    --groups)
      REPORT_MODE=1
      shift ;;
    --groups-only)
      REPORT_MODE=0
      shift ;;
    -h|--help)
      show_usage
      exit 0 ;;
    --)
      shift
      while (( $# )); do
        POSITIONAL+=("$1")
        INPUT_PROVIDED=1
        shift
      done
      break ;;
    -*)
      die_usage "flag desconhecida: $1" ;;
    *)
      POSITIONAL+=("$1")
      INPUT_PROVIDED=1
      shift ;;
  esac
done

if (( STDIN_MODE == 1 )); then
  read_stdin_paths
fi
if [[ -n "$BASE_REF" ]]; then
  git_root="$(git rev-parse --show-toplevel 2>/dev/null)" ||
    die_usage "não é um repositório git (necessário para --base)."
  git -C "$git_root" rev-parse --verify --quiet "${BASE_REF}^{commit}" >/dev/null 2>&1 ||
    die_usage "ref base inválida: $BASE_REF"
  if ! diff_out="$(git -C "$git_root" diff --name-only "$BASE_REF"...HEAD 2>/dev/null)"; then
    die_usage "não foi possível calcular o diff de $BASE_REF...HEAD"
  fi
  while IFS= read -r _line; do
    [[ -n "$_line" ]] && FILES_LIST+=("$_line")
  done <<<"$diff_out"
fi
if (( INPUT_PROVIDED == 0 )); then
  if [[ ! -t 0 ]]; then
    read_stdin_paths
  else
    die_usage "informe arquivos, --base, --files ou mande caminhos via stdin."
  fi
fi
if (( ${#POSITIONAL[@]} > 0 )); then
  for p in "${POSITIONAL[@]}"; do
    FILES_LIST+=("$p")
  done
fi

if (( ${#FILES_LIST[@]} > 0 )); then
  for p in "${FILES_LIST[@]}"; do
    add_path "$p"
  done
fi

ordered_groups() {
  if (( FULL_FLAG == 1 )); then
    printf '%s\n' "$FULL_MATRIX"
    return 0
  fi
  local g out=""
  for g in "${CANON_GROUPS[@]}"; do
    [[ -n "${GROUP_SET[$g]:-}" ]] && out+="${out:+ }$g"
  done
  printf '%s\n' "${out:-$NO_IMPACT_GROUPS}"
}

RECO="$(ordered_groups)"
if (( REPORT_MODE == 0 )); then
  printf '%s\n' "$RECO"
  exit 0
fi

echo "Arquivos alterados analisados: $CHANGED_N"
if (( CHANGED_N == 0 )); then
  echo "  (nenhum caminho no diff ou na entrada)"
else
  printf '%s\n' "${PATHS_LABELED[@]}" | sed 's/^/  /'
fi
if (( FULL_FLAG == 1 )); then
  echo "  matriz completa: caminho transversal/desconhecido ($FULL_REASON)"
fi
echo "Grupos recomendados: $RECO"
if [[ "$RECO" == "$NO_IMPACT_GROUPS" ]]; then
  echo "  (sem impacto em código do app: docs/README/teste unitário) — fallback '$NO_IMPACT_GROUPS'."
fi
echo "  bash scripts/patrol/run.sh linux $RECO"
exit 0
