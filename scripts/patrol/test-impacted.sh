#!/usr/bin/env bash
# Testes offline do impacted.sh (WORKS-119, Passo 4).
#
# Determinístico e offline: --files cobre caminho -> grupo (lib, patrol_test e
# transversais), stdin/argumentos cobrem as entradas e um repo git sintético em
# mktemp -d cobre o caminho real de `--base` (git diff). Não toca na stack: nenhum
# db/api/proxy/Patrol é executado.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMPACT="$SCRIPT_DIR/impacted.sh"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/patrol-impacted-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fails=0

check() { # <descrição> <esperado> <obtido>
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1 ($3)"
  else
    echo "FAIL $1: esperado '$2', obtido '$3'"
    fails=$((fails + 1))
  fi
}

check_rc() { # <descrição> <rc-esperado> <rc-obtido>
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1 (rc=$3)"
  else
    echo "FAIL $1: esperado rc=$2, obtido rc=$3"
    fails=$((fails + 1))
  fi
}

check_contains() { # <descrição> <trecho> <texto>
  if grep -qF -- "$2" <<<"$3"; then
    echo "ok   $1"
  else
    echo "FAIL $1: '$2' ausente na saída:"
    printf '%s\n' "$3" | sed 's/^/     | /'
    fails=$((fails + 1))
  fi
}

only() { bash "$IMPACT" --groups-only "$@" 2>/dev/null; }
files_only() { only --files "$1"; }

N_FULL="auth catalog closed_orders_actions closed_orders_readonly commercial_offline commercial_whatsapp customers_base customers_cnpj duplicates_merge faults label_scan label_scan_blurry label_scan_empty label_scan_new label_scan_partial new_order_core new_order_search orders_dashboard photos revisions warranty_delivery"
N_NONE="customers_base"

ACTUAL_FULL=""
for dir in "$REPO_ROOT"/patrol_test/*/; do
  name="$(basename "$dir")"
  [[ "$name" == support ]] && continue
  ACTUAL_FULL+="${ACTUAL_FULL:+ }$name"
done
check "matriz completa = grupos reais de patrol_test/ (ordem do run.sh)" \
  "$ACTUAL_FULL" "$(files_only 'lib/core/http/http_client.dart')"
check "matriz esperada bate com a do repositório" "$N_FULL" "$ACTUAL_FULL"

echo "1) --files: mapeamento do flutter-workshop-front (lib/)"
check "nova OS -> catalog faults label_scan* new_order_core new_order_search" \
  "catalog faults label_scan label_scan_blurry label_scan_empty label_scan_new label_scan_partial new_order_core new_order_search" \
  "$(files_only 'lib/pages/service_orders/new_order/new_order_page.dart')"
check "detalhe da OS -> closed_orders_actions closed_orders_readonly label_scan revisions warranty_delivery" \
  "closed_orders_actions closed_orders_readonly label_scan revisions warranty_delivery" \
  "$(files_only 'lib/pages/service_orders/details/service_order_details_page.dart')"
check "fotos da OS (página) -> photos + detalhe da OS" \
  "closed_orders_actions closed_orders_readonly label_scan photos revisions warranty_delivery" \
  "$(files_only 'lib/pages/service_orders/details/photos/order_photos_section.dart')"
for path in lib/pages/service_orders/label_scan/label_scan_flow.dart \
  lib/models/label_scan/label_scan_result.dart \
  lib/repositories/label_scan/label_scan_repository.dart \
  lib/services/label_scan/label_scan_service.dart; do
  check "leitura de etiqueta ($path) -> label_scan*" "label_scan label_scan_blurry label_scan_empty label_scan_new label_scan_partial" "$(files_only "$path")"
done
for group in label_scan label_scan_blurry label_scan_empty label_scan_new label_scan_partial; do
  check "patrol_test/$group/algum_test.dart -> $group" "$group" \
    "$(files_only "patrol_test/$group/algum_test.dart")"
done
check "grade de fotos do design system -> photos" "photos" \
  "$(files_only 'lib/widgets/design_system/ws_photo_grid.dart')"
check "visualizador de fotos do design system -> photos" "photos" \
  "$(files_only 'lib/widgets/design_system/ws_photo_viewer.dart')"
check "modelo da foto da OS -> photos" "photos" \
  "$(files_only 'lib/models/service_order_photo/service_order_photo.dart')"
check "repositório da foto da OS -> photos" "photos" \
  "$(files_only 'lib/repositories/service_order_photo/service_order_photo_repository.dart')"
check "serviço da foto da OS -> photos" "photos" \
  "$(files_only 'lib/services/service_order_photo/service_order_photo_service.dart')"
check "lista de OS -> orders_dashboard" "orders_dashboard" \
  "$(files_only 'lib/pages/service_orders/list/service_orders_list_page.dart')"
check "home -> commercial_whatsapp orders_dashboard" \
  "commercial_whatsapp orders_dashboard" \
  "$(files_only 'lib/pages/home/controllers/home_controller.dart')"
check "settings -> customers_base" "customers_base" \
  "$(files_only 'lib/pages/settings/settings_page.dart')"
check "settings/messages -> commercial_offline commercial_whatsapp" \
  "commercial_offline commercial_whatsapp" \
  "$(files_only 'lib/pages/settings/messages/messages_page.dart')"
check "cadastro de cliente -> customers_base customers_cnpj faults new_order_core" \
  "customers_base customers_cnpj faults new_order_core" \
  "$(files_only 'lib/pages/customers/customer_register/customer_register_page.dart')"
check "lista de clientes -> customers_base customers_cnpj duplicates_merge faults orders_dashboard" \
  "customers_base customers_cnpj duplicates_merge faults orders_dashboard" \
  "$(files_only 'lib/pages/customers/all_customers/all_customers_page.dart')"
check "aparelhos do cliente -> duplicates_merge faults new_order_core new_order_search" \
  "duplicates_merge faults new_order_core new_order_search" \
  "$(files_only 'lib/pages/customer_devices/duplicates/duplicates_page.dart')"
check "service_order (serviço) -> OS inteiro" \
  "catalog closed_orders_actions closed_orders_readonly faults new_order_core new_order_search orders_dashboard revisions warranty_delivery" \
  "$(files_only 'lib/services/service_order/service_order_service.dart')"
check "pagamentos (serviço) -> closed_orders_actions closed_orders_readonly revisions warranty_delivery" \
  "closed_orders_actions closed_orders_readonly revisions warranty_delivery" \
  "$(files_only 'lib/services/payment/payment_service.dart')"
check "contatos (serviço) -> closed_orders_actions closed_orders_readonly customers_base new_order_core new_order_search" \
  "closed_orders_actions closed_orders_readonly customers_base new_order_core new_order_search" \
  "$(files_only 'lib/services/customer_contact/customer_contact_service.dart')"
check "whatsapp (serviço) -> commercial_offline commercial_whatsapp" \
  "commercial_offline commercial_whatsapp" \
  "$(files_only 'lib/services/whatsapp/whatsapp_service.dart')"
check "catálogo de marcas -> catalog duplicates_merge new_order_core new_order_search orders_dashboard" \
  "catalog duplicates_merge new_order_core new_order_search orders_dashboard" \
  "$(files_only 'lib/models/device_brand/device_brand.dart')"
check "update (serviço) -> customers_base" "customers_base" \
  "$(files_only 'lib/services/update/update_service.dart')"
check "filtro de lista -> orders_dashboard" "orders_dashboard" \
  "$(files_only 'lib/utils/filter_utils.dart')"
check "gênero de cliente -> customers_base customers_cnpj duplicates_merge faults" \
  "customers_base customers_cnpj duplicates_merge faults" \
  "$(files_only 'lib/utils/customer_gender_util.dart')"
check "widgets/service_order -> closed_orders_actions closed_orders_readonly new_order_core new_order_search revisions warranty_delivery" \
  "closed_orders_actions closed_orders_readonly new_order_core new_order_search revisions warranty_delivery" \
  "$(files_only 'lib/widgets/service_order/repair_cycle_metrics.dart')"
check "teste unitário do front -> sem impacto" "$N_NONE" \
  "$(files_only 'test/pages/settings/settings_page_test.dart')"
check "lib/core (transversal) -> matriz completa" "$N_FULL" \
  "$(files_only 'lib/core/http/http_client.dart')"
check "lib/main.dart -> matriz completa" "$N_FULL" "$(files_only 'lib/main.dart')"
check "pubspec.yaml -> matriz completa" "$N_FULL" "$(files_only 'pubspec.yaml')"
check "lib/services/auth (login) -> matriz completa" "$N_FULL" \
  "$(files_only 'lib/services/auth/auth_service.dart')"
check "página desconhecida em lib/pages -> matriz completa" "$N_FULL" \
  "$(files_only 'lib/pages/not_found_page.dart')"

echo "2) --files: mapeamento de patrol_test/<grupo>/<file>"
for g in $ACTUAL_FULL; do
  check "patrol_test/$g/algum_test.dart -> $g" "$g" \
    "$(files_only "patrol_test/$g/algum_test.dart")"
done
check "patrol_test/new_order_core/new_order_test.dart -> new_order_core" "new_order_core" \
  "$(files_only 'patrol_test/new_order_core/new_order_test.dart')"
check "patrol_test/faults/merge_502_test.dart -> faults" "faults" \
  "$(files_only 'patrol_test/faults/merge_502_test.dart')"
check "patrol_test/auth/sad_auth_setup_test.dart -> auth" "auth" \
  "$(files_only 'patrol_test/auth/sad_auth_setup_test.dart')"
check "patrol_test/photos/order_photos_gallery_test.dart -> photos" "photos" \
  "$(files_only 'patrol_test/photos/order_photos_gallery_test.dart')"

echo "3) --files: patrol_test/support/ e transversais caem na matriz completa"
check "support/app_tester.dart -> todos os grupos" "$N_FULL" \
  "$(files_only 'patrol_test/support/app_tester.dart')"
check "support/scenario.dart -> todos os grupos" "$N_FULL" \
  "$(files_only 'patrol_test/support/scenario.dart')"
check "scripts/patrol/run.sh -> matriz completa" "$N_FULL" \
  "$(files_only 'scripts/patrol/run.sh')"
check "caminho desconhecido -> matriz completa" "$N_FULL" \
  "$(files_only 'foo/bar.xyz')"
check "patrol_test/ desconhecido -> matriz completa" "$N_FULL" \
  "$(files_only 'patrol_test/desconhecido/x_test.dart')"

echo "4) --files: alteração irrelevante cai no fallback '$N_NONE'"
check "README.md -> sem impacto" "$N_NONE" "$(files_only 'README.md')"
check "docs -> sem impacto" "$N_NONE" "$(files_only 'docs/performance-plan.md')"
check ".github -> sem impacto" "$N_NONE" "$(files_only '.github/workflows/ci.yml')"
check "teste unitário -> sem impacto" "$N_NONE" \
  "$(files_only 'test/utils/filter_utils_test.dart')"
check "--files vazio -> fallback de sanidade" "$N_NONE" "$(only --files '')"

echo "5) união determinística, dedupe e prefixo do workspace"
check "dois arquivos do front" "catalog orders_dashboard" \
  "$(only --files 'lib/pages/service_orders/list/a.dart,patrol_test/catalog/b_test.dart')"
check "duplicata não muda a saída" "orders_dashboard" \
  "$(only --files 'lib/pages/service_orders/list/a.dart lib/pages/service_orders/list/b.dart')"
check "transversal vence a união" "$N_FULL" \
  "$(only --files 'lib/services/whatsapp/x.dart lib/core/y.dart')"
check "prefixo flutter-workshop-front/" "orders_dashboard" \
  "$(files_only 'flutter-workshop-front/lib/pages/service_orders/list/x.dart')"
check "patrol_test/support + grupo também é matriz completa" "$N_FULL" \
  "$(only --files 'patrol_test/support/messages.dart patrol_test/warranty_delivery/x_test.dart')"

echo "6) tokens sempre válidos, sem duplicata e na ordem canônica"
check_tokens() {
  local desc="$1" out="$2" t seen=" " g idx prev=0
  if [[ -z "${out// /}" ]]; then
    echo "FAIL $desc: saída vazia"
    fails=$((fails + 1))
    return
  fi
  for t in $out; do
    if [[ " $N_FULL " != *" $t "* ]]; then
      echo "FAIL $desc: token inválido: '$t'"
      fails=$((fails + 1))
      return
    fi
    if [[ "$seen" == *" $t "* ]]; then
      echo "FAIL $desc: token duplicado: '$t'"
      fails=$((fails + 1))
      return
    fi
    seen+="$t "
    idx=0
    for g in $N_FULL; do
      idx=$((idx + 1))
      [[ "$g" == "$t" ]] && break
    done
    if (( idx < prev )); then
      echo "FAIL $desc: fora da ordem canônica ('$t')"
      fails=$((fails + 1))
      return
    fi
    prev=$idx
  done
  echo "ok   $desc"
}
check_tokens "saída de lib/pages" "$(files_only 'lib/pages/service_orders/details/photos/x.dart')"
check_tokens "saída de support (matriz completa)" "$(files_only 'patrol_test/support/app_tester.dart')"
check_tokens "saída de fallback" "$(files_only 'README.md')"

echo "7) entradas: argumentos, stdin e --groups"
check "argumentos posicionais" "customers_base orders_dashboard" \
  "$(bash "$IMPACT" 'lib/pages/service_orders/list/x.dart' 'patrol_test/customers_base/a_test.dart' 2>/dev/null)"
check "stdin automático (sem flags)" "orders_dashboard" \
  "$(printf 'lib/pages/service_orders/list/x.dart\n' | bash "$IMPACT" 2>/dev/null)"
check "--files - lê stdin" "catalog orders_dashboard" \
  "$(printf 'lib/pages/service_orders/list/x.dart\npatrol_test/catalog/a_test.dart\n' \
    | bash "$IMPACT" --groups-only --files - 2>/dev/null)"
check "--stdin lê stdin" "orders_dashboard" \
  "$(printf 'lib/pages/service_orders/list/x.dart\n' | bash "$IMPACT" --stdin 2>/dev/null)"
OUT_GROUPS="$(bash "$IMPACT" --groups \
  --files 'lib/pages/service_orders/list/x.dart,patrol_test/customers_base/y_test.dart' 2>/dev/null)"
check_contains "--groups mostra contagem" "Arquivos alterados analisados: 2" "$OUT_GROUPS"
check_contains "--groups mostra caminho -> grupos" \
  "lib/pages/service_orders/list/x.dart -> orders_dashboard" "$OUT_GROUPS"
check_contains "--groups mostra grupos recomendados" \
  "Grupos recomendados: customers_base orders_dashboard" "$OUT_GROUPS"
check_contains "--groups imprime comando para o run.sh" \
  "bash scripts/patrol/run.sh linux customers_base orders_dashboard" "$OUT_GROUPS"
OUT_NONE_REPORT="$(bash "$IMPACT" --groups --files 'README.md' 2>/dev/null)"
check_contains "--groups sem impacto explica fallback" "sem impacto em código do app" "$OUT_NONE_REPORT"

echo "8) --base <ref>: git diff real em repo sintético"
REPO="$TMP/repo"
git init -q "$REPO"
git -C "$REPO" config user.email "test@example.com"
git -C "$REPO" config user.name "Test"
git -C "$REPO" config commit.gpgsign false
mkdir -p "$REPO/lib/pages/service_orders/list" "$REPO/patrol_test/customers_base"
printf '// v1\n' >"$REPO/lib/pages/service_orders/list/page.dart"
printf '// v1\n' >"$REPO/patrol_test/customers_base/a_test.dart"
git -C "$REPO" add -A
git -C "$REPO" commit -q -m "base"
printf '// v2\n' >"$REPO/lib/pages/service_orders/list/page.dart"
printf '// v2\n' >"$REPO/patrol_test/customers_base/a_test.dart"
git -C "$REPO" add -A
git -C "$REPO" commit -q -m "mudanca"
check "--base HEAD~1 mapeia os caminhos do diff" "customers_base orders_dashboard" \
  "$(cd "$REPO" && bash "$IMPACT" --base HEAD~1 2>/dev/null)"
OUT_BASE_REPORT="$(cd "$REPO" && bash "$IMPACT" --groups --base HEAD~1 2>/dev/null)"
check_contains "--groups --base lista caminho do diff" \
  "patrol_test/customers_base/a_test.dart -> customers_base" "$OUT_BASE_REPORT"
check_contains "--groups --base recomenda grupos" \
  "Grupos recomendados: customers_base orders_dashboard" "$OUT_BASE_REPORT"
BASE_BAD="$TMP/base_bad.out"
(cd "$REPO" && bash "$IMPACT" --base ref-inexistente >"$BASE_BAD" 2>&1)
check_rc "ref base inválida falha (exit 2)" 2 "$?"
check_contains "ref base inválida explica o erro" "ref base inválida" "$(cat "$BASE_BAD")"
mkdir -p "$TMP/nogit"
NOGIT="$TMP/nogit.out"
(cd "$TMP/nogit" && bash "$IMPACT" --base main >"$NOGIT" 2>&1)
check_rc "--base fora de repo git falha (exit 2)" 2 "$?"
check_contains "--base fora de repo git explica o erro" "não é um repositório git" "$(cat "$NOGIT")"

echo "9) erros de uso"
USAGE_OUT="$TMP/usage.out"
bash "$IMPACT" --flag-desconhecida >"$USAGE_OUT" 2>&1
check_rc "flag desconhecida falha (exit 2)" 2 "$?"
check_contains "mostra ajuda no erro" "Uso:" "$(cat "$USAGE_OUT")"

if (( fails > 0 )); then
  echo "test-impacted.sh: $fails falha(s)"
  exit 1
fi
echo "test-impacted.sh: OK"
