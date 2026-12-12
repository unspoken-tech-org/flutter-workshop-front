#!/usr/bin/env bash
set -euo pipefail

# Captura PNGs reais de telas registradas em test/visual/capture_runner_test.dart
# Uso:
#   scripts/capture-screen.sh <scenario|all> [--viewports desktop,mobile,360] [--out <dir>]
#   scripts/capture-screen.sh --list

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

usage() {
  cat <<'EOF'
Uso:
  scripts/capture-screen.sh <scenario|all> [--viewports desktop,mobile,360] [--out <dir>]
  scripts/capture-screen.sh --list

Cenários disponíveis (aceita prefixo com '*', ex: 'os_details*'):
  os_details                    ServiceOrderDetailsPage (OS #1001)
  os_details__tab_historico     ServiceOrderDetailsPage (tab Histórico do Aparelho)
  os_details__modal_pagamento   ServiceOrderDetailsPage (modal Adicionar pagamento)
  os_details__modal_entrega     ServiceOrderDetailsPage (modal Confirmar entrega)
  os_details__snackbar_sucesso  ServiceOrderDetailsPage (snackbar de sucesso)
  os_list                       ServiceOrdersListPage (lista com 4 OS)
  os_list__empty                ServiceOrdersListPage (estado vazio)
  all                           Todos os cenários registrados

Viewports disponíveis:
  desktop      1280x900
  mobile       390x844
  360          360x800
EOF
}

if [[ $# -eq 0 ]]; then
  usage
  exit 1
fi

SCENARIO=""
VIEWPORTS="desktop,mobile"
OUT_DIR="/tmp/workshop-visual-captures"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list|-l)
      usage
      exit 0
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    --viewports)
      VIEWPORTS="${2:?Faltou valor para --viewports}"
      shift 2
      ;;
    --out)
      OUT_DIR="${2:?Faltou valor para --out}"
      shift 2
      ;;
    -*)
      echo "Opção desconhecida: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -z "$SCENARIO" ]]; then
        SCENARIO="$1"
      else
        echo "Argumento extra inesperado: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$SCENARIO" ]]; then
  echo "Informe um cenário ou 'all'." >&2
  usage >&2
  exit 1
fi

FLUTTER_BIN="$(which flutter)"
FLUTTER_ROOT="$(dirname "$(dirname "$(readlink -f "$FLUTTER_BIN")")")"

mkdir -p "$OUT_DIR"

DART_DEFINES=(
  "--dart-define=FLUTTER_ROOT=$FLUTTER_ROOT"
  "--dart-define=CAPTURE_OUT=$OUT_DIR"
  "--dart-define=CAPTURE_VIEWPORTS=$VIEWPORTS"
)

if [[ "$SCENARIO" != "all" ]]; then
  DART_DEFINES+=("--dart-define=CAPTURE_SCENARIO=$SCENARIO")
fi

cd "$REPO_ROOT"
flutter test --no-pub "${DART_DEFINES[@]}" test/visual/capture_runner_test.dart

echo ""
echo "PNGs gerados em: $OUT_DIR"
ls -lh "$OUT_DIR"/*.png 2>/dev/null || true
