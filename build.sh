#!/usr/bin/env bash
# Inline content.json and content.fr.json into index.html between the
# BEGIN/END markers so the page works when opened via file:// (no server).
#
# Safe to re-run. Source of truth stays in the JSON files; the inline
# blocks are just a cached copy used as a fallback.

set -euo pipefail

cd "$(dirname "$0")"

HTML="index.html"

if [[ ! -f "$HTML" ]]; then
  echo "[err] $HTML not found" >&2
  exit 1
fi

inline_one() {
  local key="$1"
  local file="$2"

  if [[ ! -f "$file" ]]; then
    echo "  - skip $key: $file not found"
    return
  fi

  # Validate JSON
  if ! python3 -c "import json, sys; json.load(open('$file'))" >/dev/null 2>&1; then
    echo "[err] $file is not valid JSON" >&2
    exit 1
  fi

  python3 - "$HTML" "$key" "$file" <<'PY'
import json, re, sys, pathlib

html_path, key, json_path = sys.argv[1], sys.argv[2], sys.argv[3]
html = pathlib.Path(html_path).read_text(encoding='utf-8')
payload = json.dumps(json.loads(pathlib.Path(json_path).read_text(encoding='utf-8')), ensure_ascii=False)
# Escape `</script` defensively so embedded JSON can never break out of the script tag
payload = payload.replace('</', '<\\/')
pattern = re.compile(
    r'(/\* BEGIN ' + re.escape(key) + r' \*/)(.*?)(/\* END ' + re.escape(key) + r' \*/)',
    re.DOTALL,
)
new_html, count = pattern.subn(lambda m: m.group(1) + payload + m.group(3), html, count=1)
if count == 0:
    print(f"[err] markers for {key} not found in {html_path}", file=sys.stderr)
    sys.exit(1)
pathlib.Path(html_path).write_text(new_html, encoding='utf-8')
size = len(payload)
print(f"  [ok] {key} <- {json_path} ({size} bytes inlined)")
PY
}

echo "-> Inlining content into $HTML"
inline_one "data-en" "content.json"
inline_one "data-fr" "content.fr.json"
echo "[ok] Done. Open index.html directly (file://) or via a server."
