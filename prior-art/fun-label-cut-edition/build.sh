#!/bin/sh
set -eu
cd "$(dirname "$0")"
for f in figures/*.svg; do
  inkscape "$f" --export-type=pdf --export-filename="${f%.svg}.pdf"
done
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export TEXINPUTS="../fun-edition/template//:${TEXINPUTS:-}:"
for run in 1 2 3; do
 if [ -n "${PDFFORMAT:-}" ]; then
    pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error -output-directory="$tmp" FUN.tex
 else
    pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$tmp" FUN.tex
 fi
done
cp "$tmp/FUN.pdf" FUN.pdf
if grep -E 'Overfull|undefined references|Citation.*undefined' "$tmp/FUN.log"; then
   echo 'Review required: typesetting warning(s).' >&2
   exit 1
fi
