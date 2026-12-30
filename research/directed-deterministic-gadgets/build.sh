#!/usr/bin/env bash
# Build from the original draft and its three SVGs without writing in prior-art.
set -euo pipefail
cd "$(dirname "$0")"
src=../../prior-art
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$src"/PAPER-{DRAFT.md,MAKE-TEX.py} "$work/"
mkdir "$work/figures"
cp "$src"/figures/0[123]-*.svg "$work/figures/"
(
    cd "$work"
    for svg in figures/*.svg; do
        inkscape "$svg" --export-type=pdf --export-filename="${svg%.svg}.pdf"
    done
    python3 PAPER-MAKE-TEX.py
    for pass in 1 2 3; do
        pdflatex -no-shell-escape -interaction=nonstopmode -halt-on-error \
          -jobname=PAPER-DRAFT '\RequirePackage{lmodern}\input{PAPER-DRAFT.tex}' > build.log ||
          { tail -35 build.log; exit 1; }
    done
    if grep -E 'Overfull|undefined references|Citation.*undefined|Reference.*undefined|Missing character:|^! |LaTeX Error:|Rerun to' PAPER-DRAFT.log; then
        exit 1
    fi
    grep 'Output written on' PAPER-DRAFT.log
)
cp "$work/PAPER-DRAFT.pdf" Directed-Deterministic-Gadgets.pdf
