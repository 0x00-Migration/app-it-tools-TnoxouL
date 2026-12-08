#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
pnpm="npx --yes pnpm@9"
$pnpm install --frozen-lockfile --ignore-scripts
NODE_OPTIONS=--max-old-space-size=6144 $pnpm exec vite build
public="$root/acde/public"
mkdir -p "$public"
find "$public" -mindepth 1 -delete
cp -r "$root/dist/." "$public/"
find "$public" -name '*.map' -delete
python3 "$root/acde/runtime-shims/install.py" "$public"
mv "$public/index.html" "$root/acde/index.html"
# acdev 1.2 resolves the page's bare relative references (href="favicon.ico") against acde/, where those files are
# not: point the ones that are files in public/ at the root, which acdev serves from public/
python3 - "$root/acde/index.html" "$public" <<'PY'
import os, re, sys
page, public = sys.argv[1], sys.argv[2]
text = open(page, encoding='utf-8').read()
def rooted(m):
    attr, ref = m.group(1), m.group(2)
    return f'{attr}="/{ref}"' if os.path.isfile(os.path.join(public, ref)) else m.group(0)
text = re.sub(r'\b(href|src)="(?![a-zA-Z][a-zA-Z0-9+.-]*:|/|#|\.)([^"?#]+)"', rooted, text)
open(page, 'w', encoding='utf-8').write(text)
PY
