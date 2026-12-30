#!/bin/sh
set -eu
cd "$(dirname "$0")"
paper=One-Marble-Two-Marbles
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R ./*.tex template figures "$work/"
(
    cd "$work"
    export TEXINPUTS="./template//:.:${TEXINPUTS:-}:"
    for pass in 1 2 3; do
        pdflatex -no-shell-escape -interaction=nonstopmode -halt-on-error "$paper.tex" >console.txt ||
            { tail -35 console.txt; exit 1; }
    done
    if grep -E 'Overfull|undefined references|Citation.*undefined|Reference.*undefined|Missing character:|^! |LaTeX Error:|Rerun to' "$paper.log"; then exit 1; fi
    grep -E '^(This is pdfTeX|Output written on|LaTeX Warning:|Package .* Warning:)' "$paper.log" >receipt.txt
)
mkdir -p logs
cp "$work/receipt.txt" logs/latex.log
cp "$work/$paper.pdf" .
cat logs/latex.log
