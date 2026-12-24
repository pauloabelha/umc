# FUN scientific edition: When May a Marble Stop?

New standalone anonymous manuscript, based on the selective-insulation
theorems at research baseline 15501a17580155818ba56cc989f4ee33b13f9452
(local 0a57d195701e330d38c985ae5420568e2da94f62). This edition changes the
scientific emphasis from blanket insulation to the exact minimum selected
entrance set. The older FUN and student editions are untouched.

The main text establishes the operational/ordinary quotient bridge, the
uniform residual-language criterion, the fixed-start witness hitting
condition and the explicit-table Vertex Cover reduction. The formal
statements and the literal semantic reduction have passed Lean 4.24;
the polynomial complexity verifier argument remains mathematical prose,
not a kernel-checked complexity encoding. It explicitly counts protection
labels rather than physical parts and does not claim priority. The
small example certificates are not entire published machines. The diagram
of the vertex-cover reduction depicts state transitions, not a fabricated
mechanism.

## Reproduction

Run ./build.sh (three pdflatex passes; Inkscape exports original local
vector figures). Reuses the official LIPIcs v2021 class and resources in
../fun-edition/template, with license and provenance already recorded
in that edition. Full TeX Live recommended. This managed host used the
same local PDFFORMAT, font and TEXMF paths as the previous FUN official
build. The optional FontAwesome icons are unavailable here, as in the
previous edition. No external submission or venue acceptance implied.

The source list comprises FUN.tex, body.tex, bibliography.tex, artifact.tex,
build.sh, and two SVG files in figures/ with their generated PDFs. FUN.pdf
is the compiled output. SHA256SUMS pins this edition's final files;
the Lean baseline remains separate. See the appendix for exact theorem
names, build audit and finite screen commands.

The historical FUN 2026 20-page limit is respected even including
references and appendices. Verify the chosen venue's current requirements,
authorship, conflicts and disclosures before submission.

**Erratum:** Theorem 4's general tagged witness condition is correct.
For the concrete model studied here, the commentary immediately
after it overstates the need for multiple witnesses per bad word.
See `../label-cut/README.md` and the Lean theorem
`PriorArt.WordEndpoint.representative_iff` for the corrected
word-level criterion and stronger label-cut equivalence.
This historical edition is retained rather than silently replaced.
