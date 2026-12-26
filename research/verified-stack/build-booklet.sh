#!/bin/sh
set -eu
cd "$(dirname "$0")"
trap 'rm -f booklet-print.md booklet-print.html' EXIT
python3 - <<'PY'
from pathlib import Path
s=Path('UMC-Booklet.md').read_text().replace('\\newpage','<div class="page-break"></div>')
Path('booklet-print.md').write_text(s)
PY
pandoc booklet-print.md --standalone --mathml --css booklet.css -o booklet-print.html
node build-booklet.mjs
pdfinfo UMC-Booklet.pdf | grep -E '^(Pages|Page size|File size):'
