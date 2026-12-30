#!/usr/bin/env bash
# Compile in isolation. Tectonic resolves the bundle normally unless a local
# cache is requested. Latin Modern is also available in Debian's lmodern.
set -euo pipefail
cd "$(dirname "$0")"
paper=One-Wire-Three-Marbles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp ./*.tex "$tmp/"
for item in *.cls *.sty *.bst figures; do
    if [[ -e "$item" ]]; then cp -r "$item" "$tmp/"; fi
done
(
    cd "$tmp"
    for directory in /usr/share/texmf/fonts/{opentype,tfm,type1}/public/lm /usr/share/texlive/texmf-dist/fonts/type1/public/amsfonts/symbols; do
        if [[ -d "$directory" ]]; then ln -s "$directory"/* .; fi
    done
    tectonic -X compile --keep-logs "$@" "$paper.tex" 2>&1 | tee build.txt
    if grep -Ei 'undefined (references|citations|control sequence)|((Reference|Citation) .* undefined)|^! |^LaTeX Error:|Missing character:|Overfull \\[hv]box' "$paper.log"; then
        exit 1
    fi
    test -s "$paper.pdf"
)
cp "$tmp/$paper.pdf" .
mkdir -p logs
cp "$tmp/build.txt" logs/latex.log
