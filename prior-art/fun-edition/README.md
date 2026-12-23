# When a Marble Cannot Stop

Full English research manuscript, in anonymous provisional submission form.
The mathematical baseline is commit f5159fa, with the terminating separation
and constructive boundary-insulation theorems checked. The revision
explicitly distinguishes the original fixed interface from the stateless
wrapper, and attributes the diode-protection suggestion to Chung et al.
(Section 6.2). The article is separate from PAPER-DRAFT.md: it develops
the main theorem from a concrete marble problem, then gives proofs and
case studies. It makes no assertion of publication acceptance, physical
universality, or a solution of the unrestricted gizmo simulation problem.

## Build

Run ./build.sh in this directory (or invoke it from another directory).
It uses the official Dagstuhl LIPIcs v2021.1.3 class and unmodified class
assets in template/; the official author-kit archive was obtained from
https://submission.dagstuhl.de/styles/download-tag/lipics/v2021.1.3/authors/zip
and had SHA-256 b9a4a6d6b44444cc4b9463c8d402e8f41b87e411a344b4af2508cd5bed6c19ef.
License included. Full TeX Live, pdfLaTeX, and (if figures have to be
regenerated) Inkscape are required. A minimal managed TeX installation
may require PDFFORMAT and TEXMF paths. The verified official-class build
used a local unmodified soul package recovered from the official TeX Live
archive at https://mirrors.ctan.org/systems/texlive/tlnet/archive/soul.tar.xz
(SHA-256 a28cc60741ec670a7f5fd54347268ab3e9e98091238ae01c86ca2ea624bda7b1).
The final build also uses scalable Latin Modern, from the official TeX Live\narchive https://mirrors.ctan.org/systems/texlive/tlnet/archive/lm.tar.xz\n(SHA-256 6ecafd1f066d189a0688c10572a01d45c231fa236d6ec1cca726ca4eef41e57c),\nlocally extracted with a merged pdftex font map. Microtype expansion remains\ndisabled in the wrapper for compatibility with minimal installations. The\nclass omits optional FontAwesome icons on this host; install fontawesome5 on\na complete installation for final submission.

The delivered PDF uses the real LIPIcs class, not the standard article
fallback. ./build.sh --provisional is provided only for environments
where official class dependencies cannot be installed. Both wrappers
share all prose, mathematics, references and appendix.

The shape follows science-first FUN precedents (one concrete problem,
scoped theorem/counterexample, proof, applications and limits), including
the actual FUN 2018 robot-gadget paper cited in the manuscript and
https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.FUN.2024.31.
FUN2026's archived CFP (https://fun2026.limos.fr/cfp/) used a 20-page limit
excluding title and bibliography but including appendices. This is a
historical guideline, not a claim about a future call. Author identity,
disclosures, venue metadata and final bibliography style require author
review and the chosen venue's live requirements before submission.

## Source and figures

FUN.tex is the official wrapper; abstract.tex, body.tex, bibliography.tex,
and artifact.tex contain the full text. The four vector diagrams included in the revised paper are
exported from SVGs in ../figures. They describe abstract behavior;
they are not collision-qualified renderings. See the appendix for formal
declaration names and exact strength of the checked results.

No use of the complete manuscript as a proof certificate is implied.
Lean validates the formal claims against the implemented semantics, not
against every sentence of exposition; independent review remains necessary.
