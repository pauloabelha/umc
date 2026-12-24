# FUN scientific edition: selective entrance protection and directed label cut

This standalone anonymous edition develops the exact bidirectional
minimum-label-cut equivalence proposed in the independent review of
the 39b729c paper. It retains the original quotient bridge and local
uniform residual theorem, corrects the representative-witness
discussion for the concrete endpoint model, and proves the forward
and reverse reductions, the N² witness bound and the 1-versus-k gap.
The original paper editions remain unchanged.

The semantic bridges, graph compression, bounded witness and reverse
quotient proofs are formalized in Lean 4.24.0. Polynomial explicit
table size, graph enumeration and NP-completeness have separate
mathematical arguments. The appendix records exact theorem names.
The article gives proper credit to established label-cut and automata
work; no novelty priority or hardware realization is claimed.

## Reproduction

Run ./build.sh (three pdflatex passes; Inkscape exports local figures).
It reuses the official LIPIcs v2021 class and resources in
../fun-edition/template. Full TeX Live recommended.
See ../label-cut/PRIOR-ART.md for the research positioning,
and reviewer_replay.py/txt in that directory for the independent
finite replay. The PDF, all TeX and SVG sources, generated figure
PDFs, and build script are pinned by SHA256SUMS.
