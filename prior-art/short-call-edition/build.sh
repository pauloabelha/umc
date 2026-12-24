#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export TEXINPUTS="../fun-edition/template//:${TEXINPUTS:-}:"
for run in 1 2 3; do
 if [ -n "${PDFFORMAT:-}" ]; then
    pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error -output-directory="$tmp" SHORT-CALLS.tex
 else
    pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$tmp" SHORT-CALLS.tex
 fi
done
cp "$tmp/SHORT-CALLS.pdf" SHORT-CALLS.pdf
if grep -E 'Overfull|undefined references|Citation.*undefined' "$tmp/SHORT-CALLS.log"; then
   echo 'Review required: typesetting warning(s).' >&2
   exit 1
fi
