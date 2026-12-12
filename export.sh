#!/usr/bin/env bash
# Export the CV to A4 PDFs via headless Chrome: V2 (v2/), the V1 default CV
# and every V1 variant in variants/, each in EN + FR.
# Usage:
#   ./export.sh                    # everything
#   ./export.sh en                 # only English (all versions)
#   ./export.sh fr lead-dev        # only French, only the lead-dev variant
#   ./export.sh default            # only the V1 default CV (both languages)
#   ./export.sh v2                 # only the V2 CV (both languages); same for v3
#   ./export.sh v2-halo            # one alternative V2 design (v2/<design>/)
# Output: Kevin-RIOU-CV-<lang>.pdf (V1 default), Kevin-RIOU-CV-<variant>-<lang>.pdf,
#         Kevin-RIOU-CV-v2-<lang>.pdf, Kevin-RIOU-CV-v2-<design>-<lang>.pdf

set -euo pipefail

cd "$(dirname "$0")"

PORT="${PORT:-8767}"
OUT_DIR="${OUT_DIR:-.}"
NAME="${NAME:-Kevin-RIOU-CV}"

CHROME=""
for candidate in \
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  "/Applications/Chromium.app/Contents/MacOS/Chromium" \
  "$(command -v google-chrome || true)" \
  "$(command -v chromium || true)" \
  "$(command -v chrome || true)"; do
  if [[ -n "$candidate" && -x "$candidate" ]]; then
    CHROME="$candidate"
    break
  fi
done

if [[ -z "$CHROME" ]]; then
  echo "[err] No Chrome / Chromium binary found." >&2
  exit 1
fi

ALL_VARIANTS=("v3" "v2")
for d in v2/*/index.html; do
  [[ -f "$d" ]] && ALL_VARIANTS+=("v2-$(basename "$(dirname "$d")")")
done
ALL_VARIANTS+=("default")
for f in variants/*.en.json; do
  [[ -f "$f" ]] && ALL_VARIANTS+=("$(basename "$f" .en.json)")
done

# Args are either languages (2 letters) or variant names
LANGS=()
VARIANTS=()
for arg in "$@"; do
  if [[ "$arg" =~ ^[a-z]{2}$ ]]; then LANGS+=("$arg"); else VARIANTS+=("$arg"); fi
done
[[ ${#LANGS[@]} -eq 0 ]] && LANGS=("en" "fr")
[[ ${#VARIANTS[@]} -eq 0 ]] && VARIANTS=("${ALL_VARIANTS[@]}")

mkdir -p "$OUT_DIR"

# Sync inline JSON into cv.html so the page works under file:// too.
if [[ -x "./build.sh" ]]; then
  ./build.sh >/dev/null
fi

echo "->Starting local server on port $PORT..."
python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 &
SERVER_PID=$!
cleanup() {
  kill "$SERVER_PID" 2>/dev/null || true
}
trap cleanup EXIT

# Wait for server to come up (max ~3s)
for _ in {1..30}; do
  if curl -fsS "http://127.0.0.1:$PORT/" >/dev/null 2>&1; then
    break
  fi
  sleep 0.1
done

for VARIANT in "${VARIANTS[@]}"; do
  for LANG_CODE in "${LANGS[@]}"; do
    if [[ "$VARIANT" =~ ^v[0-9]+$ ]]; then
      URL="http://127.0.0.1:$PORT/$VARIANT/index.html?lang=$LANG_CODE"
      OUT="$OUT_DIR/$NAME-$VARIANT-$LANG_CODE.pdf"
    elif [[ "$VARIANT" == v2-* ]]; then
      URL="http://127.0.0.1:$PORT/v2/${VARIANT#v2-}/index.html?lang=$LANG_CODE"
      OUT="$OUT_DIR/$NAME-$VARIANT-$LANG_CODE.pdf"
    elif [[ "$VARIANT" == "default" ]]; then
      URL="http://127.0.0.1:$PORT/cv.html?lang=$LANG_CODE"
      OUT="$OUT_DIR/$NAME-$LANG_CODE.pdf"
    else
      URL="http://127.0.0.1:$PORT/cv.html?v=$VARIANT&lang=$LANG_CODE"
      OUT="$OUT_DIR/$NAME-$VARIANT-$LANG_CODE.pdf"
    fi

    echo "->Rendering $VARIANT/$LANG_CODE ->$OUT"
    rm -f "$OUT"
    "$CHROME" \
      --headless=new \
      --disable-gpu \
      --no-sandbox \
      --hide-scrollbars \
      --no-pdf-header-footer \
      --run-all-compositor-stages-before-draw \
      --virtual-time-budget=10000 \
      --print-to-pdf="$OUT" \
      "$URL" >/dev/null 2>&1

    if [[ -f "$OUT" ]]; then
      SIZE=$(du -h "$OUT" | cut -f1)
      echo "  [ok] $OUT ($SIZE)"
    else
      echo "  [err] Failed to render $VARIANT/$LANG_CODE" >&2
      exit 1
    fi
  done
done

echo "[ok] Done."
