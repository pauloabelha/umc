#!/bin/sh
set -eu
cd "$(dirname "$0")"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT HUP INT TERM
cp STUDENT.tex "$out/"
(
 cd "$out"
 for pass in 1 2; do
   if [ -n "${PDFFORMAT:-}" ]; then
     pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error STUDENT.tex
   else
     pdflatex -interaction=nonstopmode -halt-on-error STUDENT.tex
   fi
 done
 if grep -E 'Overfull|undefined references|LaTeX Font Warning' STUDENT.log; then
   echo 'Review required: typesetting warning(s).' >&2
   exit 1
 fi
)
cp "$out/STUDENT.pdf" STUDENT.pdf
