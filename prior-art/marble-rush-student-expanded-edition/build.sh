#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
args=()
if [[ -n "${PDFFORMAT:-}" ]]; then args+=("-fmt=$PDFFORMAT"); fi
for i in 1 2; do pdflatex "${args[@]}" -halt-on-error -interaction=nonstopmode STUDENT.tex > build.log; done
pdfinfo STUDENT.pdf
