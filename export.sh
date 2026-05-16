#!/usr/bin/env bash
# Export the CV to A4 PDFs (EN + FR) via headless Chrome.
# Usage:
#   ./export.sh                # exports both languages
#   ./export.sh en             # only English
#   ./export.sh fr             # only French
#   ./export.sh en fr          # explicit list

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

LANGS=("$@")
if [[ ${#LANGS[@]} -eq 0 ]]; then
  LANGS=("en" "fr")
fi

mkdir -p "$OUT_DIR"

# Sync inline JSON into index.html so the page works under file:// too.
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

for LANG_CODE in "${LANGS[@]}"; do
  if [[ "$LANG_CODE" == "en" ]]; then
    URL="http://127.0.0.1:$PORT/"
  else
    URL="http://127.0.0.1:$PORT/?lang=$LANG_CODE"
  fi
  OUT="$OUT_DIR/$NAME-$LANG_CODE.pdf"

  echo "->Rendering $LANG_CODE ->$OUT"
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
    echo "  [err] Failed to render $LANG_CODE" >&2
    exit 1
  fi
done

echo "[ok] Done."
