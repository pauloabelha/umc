#!/bin/sh
set -eu
cd "$(dirname "$0")"
python figures.py
export TEXINPUTS="../umc-prior-art/prior-art/fun-edition/template//:/tmp/umc-lm-source/tex//:/tmp/umc-soul-source/tex//:/usr/share/texlive/texmf-dist/tex//:${TEXINPUTS:-}:"
export TEXMF=/usr/share/texlive/texmf-dist
export TEXMFCNF=/usr/share/texlive/texmf-dist/web2c:/usr/share/texmf/web2c:/etc/texmf/web2c
export TFMFONTS=/tmp/umc-lm-source/fonts/tfm//:/usr/share/texlive/texmf-dist/fonts/tfm//:
export VFFONTS=/tmp/umc-lm-source/fonts/vf//:/usr/share/texlive/texmf-dist/fonts/vf//:
export T1FONTS=/tmp/umc-lm-source/fonts/type1//:/usr/share/texlive/texmf-dist/fonts/type1//:
export ENCFONTS=/tmp/umc-lm-source/fonts/enc//:/usr/share/texlive/texmf-dist/fonts/enc//:
export TEXFONTMAPS=/tmp/umc-fun-root-test:/usr/share/texlive/texmf-dist/fonts/map//:
for i in 1 2 3; do pdflatex -fmt=/tmp/pitt-tex-build/pdflatex.fmt -interaction=nonstopmode -halt-on-error FUN.tex > build.log; done
pdfinfo FUN.pdf
if grep -E 'Overfull|undefined references|Citation.*undefined' FUN.log; then exit 1; fi
