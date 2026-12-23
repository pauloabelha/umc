#!/bin/sh
# For official LIPIcs format: a full TeX Live installation. For a minimal
# installation the explicit --provisional choice gives the same manuscript
# in the standard article class, not a counterfeit LIPIcs template.
set -eu
cd "$(dirname "$0")"
case "${1:-}" in
  "") name=FUN;;
  --provisional) name=FUN-provisional;;
  *) echo "Usage: $0 [--provisional]" >&2; exit 2;;
esac
# Export original diagrams if their PDF derivatives are not available.
for stem in 01-native-bases 02-directed-contraction 03-checkpoint-carriers 04-terminating-separation 05-insulation; do
  if [ ! -f "../figures/$stem.pdf" ] || [ "../figures/$stem.svg" -nt "../figures/$stem.pdf" ]; then
    inkscape "../figures/$stem.svg" --export-type=pdf --export-filename="../figures/$stem.pdf"
  fi
done
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export TEXINPUTS="./template//:${TEXINPUTS:-}:"
for run in 1 2; do
  if [ -n "${PDFFORMAT:-}" ]; then
    pdflatex -fmt="$PDFFORMAT" -interaction=nonstopmode -halt-on-error -output-directory="$tmp" "$name.tex"
  else
    pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$tmp" "$name.tex"
  fi
done
cp "$tmp/$name.pdf" "$name.pdf"
if grep -E 'Overfull|undefined references' "$tmp/$name.log"; then
  echo "Review required: typesetting warning(s)." >&2
fi
