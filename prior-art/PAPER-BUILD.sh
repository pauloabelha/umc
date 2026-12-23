#!/bin/sh
# Run from any directory. Standard TeX Live with amsmath, graphicx, longtable,
# booktabs, array, calc, geometry, microtype, caption, hyperref; Python 3,
# Pandoc and Inkscape. PDF figures are exported from original SVGs.
set -eu
cd "$(dirname "$0")"
for f in figures/01-native-bases figures/02-directed-contraction figures/03-checkpoint-carriers; do
  inkscape "$f.svg" --export-type=pdf --export-filename="$f.pdf"
done
python3 PAPER-MAKE-TEX.py
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT HUP INT TERM
# Normal installations need no special settings. A caller with a managed
# minimal TeX installation may set TEXMF/TEXMFVAR/TEXFONTMAPS etc. explicitly
# and provide PDFFORMAT=/path/to/pdflatex.fmt.
for run in 1 2; do
  if [ -n "${PDFFORMAT:-}" ]; then
    pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error -output-directory="$out" PAPER-DRAFT.tex
  else
    pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$out" PAPER-DRAFT.tex
  fi
done
cp "$out/PAPER-DRAFT.pdf" PAPER-DRAFT.pdf
