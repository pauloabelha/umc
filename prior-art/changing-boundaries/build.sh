#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export SOURCE_DATE_EPOCH=1798070400
for run in 1 2 3; do
 if [ -n "${PDFFORMAT:-}" ]; then
    pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error -output-directory="$tmp" BOUNDARIES.tex
 else
    pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$tmp" BOUNDARIES.tex
 fi
done
cp "$tmp/BOUNDARIES.pdf" BOUNDARIES.pdf
if grep -E 'Overfull|undefined references|Citation.*undefined' "$tmp/BOUNDARIES.log"; then
   echo 'Review required: typesetting warning(s).' >&2
   exit 1
fi
