#!/bin/sh
set -eu
cd "$(dirname "$0")"
for pass in 1 2; do
  if [ -n "${PDFFORMAT:-}" ]; then pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error STUDENT.tex; else pdflatex -interaction=nonstopmode -halt-on-error STUDENT.tex; fi
done
if grep -E 'Overfull|undefined references|LaTeX Font Warning' STUDENT.log; then exit 1; fi
