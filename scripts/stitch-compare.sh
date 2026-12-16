#!/usr/bin/env bash
set -euo pipefail

# Confere a fidelidade visual de uma tela do Stitch (HTML) contra a captura
# real do Flutter. O diff é sinal, não bloqueio (PRD §2.3.2 / §2.3.2.1).
#
# Uso:
#   scripts/stitch-compare.sh <screen.html> <cenario> [--viewport|--viewports desktop|mobile] [--out <dir>]

usage() {
  cat <<'USAGE'
Uso:
  scripts/stitch-compare.sh <screen.html> <cenario> [--viewport|--viewports desktop|mobile] [--out <dir>]

Gera em <out> (padrão: /tmp/stitch-check/<cenario>-<viewport>):
  stitch.png   HTML do Stitch renderizado no Chromium headless
  flutter.png  captura real da tela via scripts/capture-screen.sh
  diff.png     ImageMagick compare -metric AE -fuzz 10%
  sheet.png    stitch | flutter | diff lado a lado, com rótulos

Opções:
  --viewport, --viewports desktop|mobile  Viewport da conferência (padrão: desktop)
  --out <dir>                             Diretório de saída
  --help                                  Mostra esta ajuda
USAGE
}

if [[ $# -eq 0 ]]; then
  usage >&2
  exit 1
fi

HTML=""
SCENARIO=""
VIEWPORT="desktop"
OUT_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --viewport|--viewports)
      VIEWPORT="${2:?Faltou valor para $1}"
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
      if [[ -z "$HTML" ]]; then
        HTML="$1"
      elif [[ -z "$SCENARIO" ]]; then
        SCENARIO="$1"
      else
        echo "Argumento extra inesperado: $1" >&2
        usage >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$HTML" || -z "$SCENARIO" ]]; then
  echo "Informe <screen.html> e <cenario>." >&2
  usage >&2
  exit 1
fi

if [[ "$VIEWPORT" != "desktop" && "$VIEWPORT" != "mobile" ]]; then
  echo "Viewport inválido: \"$VIEWPORT\" (use desktop ou mobile)." >&2
  exit 1
fi

if [[ ! -f "$HTML" ]]; then
  echo "HTML não encontrado: $HTML" >&2
  exit 1
fi

MAGICK_BIN="$(command -v magick || true)"
if [[ -z "$MAGICK_BIN" ]]; then
  echo "Erro: ImageMagick (magick) não encontrado no PATH." >&2
  exit 1
fi

CHROME_BIN="$(command -v chromium || command -v google-chrome-stable || true)"
if [[ -z "$CHROME_BIN" ]]; then
  echo "Erro: chromium (ou google-chrome-stable) não encontrado no PATH." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ -z "$OUT_DIR" ]]; then
  OUT_DIR="/tmp/stitch-check/${SCENARIO}-${VIEWPORT}"
fi
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
# Evita reaproveitar imagens de uma execução anterior na mesma pasta.
rm -f "$OUT_DIR"/{stitch,flutter,diff,sheet}.png
HTML_ABS="$(realpath "$HTML")"

if [[ "$VIEWPORT" == "desktop" ]]; then
  VIEWPORT_WIDTH=1280
else
  VIEWPORT_WIDTH=390
fi

TMP_CAPTURE="$(mktemp -d "${TMPDIR:-/tmp}/stitch-compare-flutter.XXXXXX")"
CHROME_PROFILE="$(mktemp -d "${TMPDIR:-/tmp}/stitch-compare-chrome.XXXXXX")"
cleanup() {
  rm -rf "$TMP_CAPTURE" "$CHROME_PROFILE"
}
trap cleanup EXIT

echo "Capturando Flutter: cenário '$SCENARIO' ($VIEWPORT)..." >&2
if ! "$REPO_ROOT/scripts/capture-screen.sh" "$SCENARIO" \
  --viewports "$VIEWPORT" \
  --out "$TMP_CAPTURE" >"$OUT_DIR/capture-screen.log" 2>&1; then
  echo "Falha na captura do Flutter (log em $OUT_DIR/capture-screen.log):" >&2
  cat "$OUT_DIR/capture-screen.log" >&2
  exit 1
fi

EXPECTED_FLUTTER="$TMP_CAPTURE/${SCENARIO}_${VIEWPORT}.png"
if [[ ! -f "$EXPECTED_FLUTTER" ]]; then
  mapfile -t CANDIDATES < <(find "$TMP_CAPTURE" -maxdepth 1 -type f -name "*_${VIEWPORT}.png" | sort)
  if [[ ${#CANDIDATES[@]} -eq 1 ]]; then
    EXPECTED_FLUTTER="${CANDIDATES[0]}"
  else
    echo "Erro: captura do Flutter não gerou ${SCENARIO}_${VIEWPORT}.png em $TMP_CAPTURE." >&2
    ls -1 "$TMP_CAPTURE" >&2 || true
    exit 1
  fi
fi
cp "$EXPECTED_FLUTTER" "$OUT_DIR/flutter.png"

FLUTTER_W="$("$MAGICK_BIN" identify -format '%w' "$OUT_DIR/flutter.png")"
FLUTTER_H="$("$MAGICK_BIN" identify -format '%h' "$OUT_DIR/flutter.png")"

# A captura do Flutter usa devicePixelRatio > 1 (ex.: 1920px para 1280 lógicos).
# Renderiza o HTML na mesma escala para que 1 px lógico tenha o mesmo tamanho nos dois lados.
DPR="$(awk -v fw="$FLUTTER_W" -v vw="$VIEWPORT_WIDTH" 'BEGIN { printf "%.4g", fw / vw }')"
LOGICAL_H="$(awk -v fh="$FLUTTER_H" -v d="$DPR" 'BEGIN { printf "%d", (fh / d) + 0.5 }')"

echo "Renderizando HTML no Chromium: ${VIEWPORT_WIDTH}x${LOGICAL_H} @${DPR}x..." >&2
CHROME_STATUS=0
"$CHROME_BIN" \
  --headless=new \
  --disable-gpu \
  --hide-scrollbars \
  --no-sandbox \
  --disable-dev-shm-usage \
  --user-data-dir="$CHROME_PROFILE" \
  --virtual-time-budget=8000 \
  --force-device-scale-factor="$DPR" \
  --window-size="${VIEWPORT_WIDTH},${LOGICAL_H}" \
  --screenshot="$OUT_DIR/stitch.png" \
  "file://${HTML_ABS}" >"$OUT_DIR/chromium.log" 2>&1 || CHROME_STATUS=$?

if [[ $CHROME_STATUS -ne 0 || ! -f "$OUT_DIR/stitch.png" ]]; then
  echo "Erro: Chromium (exit $CHROME_STATUS) não gerou $OUT_DIR/stitch.png (log em $OUT_DIR/chromium.log):" >&2
  cat "$OUT_DIR/chromium.log" >&2
  exit 1
fi

STITCH_W="$("$MAGICK_BIN" identify -format '%w' "$OUT_DIR/stitch.png")"
STITCH_H="$("$MAGICK_BIN" identify -format '%h' "$OUT_DIR/stitch.png")"

if [[ "$STITCH_W" != "$FLUTTER_W" || "$STITCH_H" != "$FLUTTER_H" ]]; then
  CANVAS_W=$(( STITCH_W > FLUTTER_W ? STITCH_W : FLUTTER_W ))
  CANVAS_H=$(( STITCH_H > FLUTTER_H ? STITCH_H : FLUTTER_H ))
  echo "Normalizando tamanhos (${STITCH_W}x${STITCH_H} e ${FLUTTER_W}x${FLUTTER_H}) para ${CANVAS_W}x${CANVAS_H} em #F6F6F3..." >&2
  "$MAGICK_BIN" "$OUT_DIR/stitch.png" -background '#F6F6F3' -gravity NorthWest \
    -extent "${CANVAS_W}x${CANVAS_H}" "$TMP_CAPTURE/stitch_norm.png"
  "$MAGICK_BIN" "$OUT_DIR/flutter.png" -background '#F6F6F3' -gravity NorthWest \
    -extent "${CANVAS_W}x${CANVAS_H}" "$TMP_CAPTURE/flutter_norm.png"
  mv "$TMP_CAPTURE/stitch_norm.png" "$OUT_DIR/stitch.png"
  mv "$TMP_CAPTURE/flutter_norm.png" "$OUT_DIR/flutter.png"
fi

set +e
DIFF_METRIC="$("$MAGICK_BIN" compare -metric AE -fuzz 10% \
  "$OUT_DIR/stitch.png" "$OUT_DIR/flutter.png" "$OUT_DIR/diff.png" 2>&1)"
DIFF_STATUS=$?
set -e
if [[ $DIFF_STATUS -gt 1 ]]; then
  echo "Erro no ImageMagick compare (exit $DIFF_STATUS): $DIFF_METRIC" >&2
  exit 1
fi
DIFF_METRIC="$(printf '%s' "$DIFF_METRIC" | tr -d '\r\n' | sed 's/^ *//;s/ *$//')"
if [[ ! -f "$OUT_DIR/diff.png" ]]; then
  "$MAGICK_BIN" "$OUT_DIR/stitch.png" "$OUT_DIR/flutter.png" \
    -compose difference -composite "$OUT_DIR/diff.png"
fi

FONT_ARGS=()
LABEL_FONT="$(find "$REPO_ROOT/assets/fonts" -name 'Inter-Medium.ttf' -print -quit 2>/dev/null || true)"
if [[ -n "$LABEL_FONT" ]]; then
  FONT_ARGS=(-font "$LABEL_FONT")
fi

label_image() {
  local source="$1"
  local label="$2"
  local dest="$3"
  "$MAGICK_BIN" "$source" \
    -background '#F6F6F3' \
    -gravity North \
    -splice 0x48 \
    -fill '#161614' \
    "${FONT_ARGS[@]}" \
    -pointsize 28 \
    -annotate +0+10 "$label" \
    "$dest"
}

label_image "$OUT_DIR/stitch.png" "Stitch (HTML) · ${VIEWPORT}" "$TMP_CAPTURE/label_stitch.png"
label_image "$OUT_DIR/flutter.png" "Flutter (${SCENARIO}) · ${VIEWPORT}" "$TMP_CAPTURE/label_flutter.png"
label_image "$OUT_DIR/diff.png" "Diff (AE -fuzz 10%)" "$TMP_CAPTURE/label_diff.png"

"$MAGICK_BIN" \
  "$TMP_CAPTURE/label_stitch.png" \
  "$TMP_CAPTURE/label_flutter.png" \
  "$TMP_CAPTURE/label_diff.png" \
  +append "$OUT_DIR/sheet.png"

echo ""
echo "stitch:  $OUT_DIR/stitch.png"
echo "flutter: $OUT_DIR/flutter.png"
echo "diff:    $OUT_DIR/diff.png"
echo "sheet:   $OUT_DIR/sheet.png"
echo "métrica: AE=${DIFF_METRIC} (fuzz 10%)"
