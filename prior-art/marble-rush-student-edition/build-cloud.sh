#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
export TEXINPUTS=.:/usr/share/texlive/texmf-dist/tex//:/usr/share/texmf/tex//:
export TFMFONTS=/usr/share/texlive/texmf-dist/fonts/tfm//:/usr/share/texmf/fonts/tfm//:
export T1FONTS=/usr/share/texlive/texmf-dist/fonts/type1//:/usr/share/texmf/fonts/type1//:
export TEXFONTMAPS=/tmp/pitt-tex-build:/usr/share/texlive/texmf-dist/fonts/map//:/usr/share/texmf/fonts/map//:
export ENCFONTS=/usr/share/texlive/texmf-dist/fonts/enc//:/usr/share/texmf/fonts/enc//:
export TEXMFVAR=/tmp/pitt-texmf-var TEXMFCONFIG=/tmp/pitt-texmf-config PDFFORMAT=/tmp/pitt-tex-build/pdflatex.fmt
./build.sh
