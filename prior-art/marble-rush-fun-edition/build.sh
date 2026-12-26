#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 figures.py
export TEXINPUTS="./template//:${TEXINPUTS:-}:"
for i in 1 2 3; do pdflatex -interaction=nonstopmode -halt-on-error FUN.tex > build.log; done
if grep -E 'Overfull|undefined references|Citation.*undefined' FUN.log; then exit 1; fi
pdfinfo FUN.pdf
