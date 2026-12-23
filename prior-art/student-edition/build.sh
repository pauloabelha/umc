#!/bin/sh
set -e
cd "$(dirname "$0")"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT HUP INT TERM
cp UMC-STUDENT.tex "$out/"
for name in 01-native-bases 02-directed-contraction 03-checkpoint-carriers 05-insulation; do
 inkscape "../figures/$name.svg" --export-type=pdf --export-filename="$out/$name.pdf"
done
(
 cd "$out"
 for pass in 1 2; do
   if [ -n "${PDFFORMAT:-}" ]; then
     pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error UMC-STUDENT.tex
   else
     pdflatex -interaction=nonstopmode -halt-on-error UMC-STUDENT.tex
   fi
 done
 if grep -E 'Overfull|undefined references|LaTeX Font Warning' UMC-STUDENT.log; then
   echo "Review final-pass typesetting warnings." >&2
 fi
)
cp "$out/UMC-STUDENT.pdf" UMC-STUDENT.pdf
