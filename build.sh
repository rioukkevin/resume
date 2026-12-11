#!/usr/bin/env bash
# Inline every content file into cv.html between the BEGIN/END data-all
# markers so the page works when opened via file:// (no server).
#
# The inline block is a JSON map:
#   content.json            -> "en"
#   content.<lang>.json     -> "<lang>"
#   variants/<v>.<lang>.json -> "<v>.<lang>"
#
# Safe to re-run. Source of truth stays in the JSON files; the inline
# block is just a cached copy used as a fallback.

set -euo pipefail

cd "$(dirname "$0")"

HTML="cv.html"

if [[ ! -f "$HTML" ]]; then
  echo "[err] $HTML not found" >&2
  exit 1
fi

echo "-> Inlining content into $HTML"

python3 - "$HTML" <<'PY'
import json, re, sys, pathlib

html_path = pathlib.Path(sys.argv[1])

files = {'en': pathlib.Path('content.json')}
for f in sorted(pathlib.Path('.').glob('content.*.json')):
    files[f.name.split('.')[1]] = f
for f in sorted(pathlib.Path('variants').glob('*.json')):
    files[f.stem] = f  # "<variant>.<lang>"

data = {}
for key, path in files.items():
    try:
        data[key] = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, json.JSONDecodeError) as e:
        print(f"[err] {path}: {e}", file=sys.stderr)
        sys.exit(1)
    print(f"  [ok] {key} <- {path}")

payload = json.dumps(data, ensure_ascii=False)
# Escape `</script` defensively so embedded JSON can never break out of the script tag
payload = payload.replace('</', '<\\/')

html = html_path.read_text(encoding='utf-8')
pattern = re.compile(r'(/\* BEGIN data-all \*/)(.*?)(/\* END data-all \*/)', re.DOTALL)
new_html, count = pattern.subn(lambda m: m.group(1) + payload + m.group(3), html, count=1)
if count == 0:
    print(f"[err] data-all markers not found in {html_path}", file=sys.stderr)
    sys.exit(1)
html_path.write_text(new_html, encoding='utf-8')
print(f"  {len(payload)} bytes inlined")
PY

echo "[ok] Done. Open cv.html directly (file://) or via a server."
