# Student edition

`UMC-STUDENT.pdf` is the standalone instructional companion to the deterministic-gadget paper: 30 pages, with worked proof arguments, terminating ordinary/strict-language separation, the three native computational cases, a common-basis comparison, seven exercises and solutions. It makes no new physical qualification claim.

Build from any directory with `./build.sh` (TeX Live with amsmath, amssymb, graphicx, xcolor, booktabs, array, geometry and hyperref, plus Inkscape). All figures are exported from the shared original SVG sources into a temporary directory; the only persistent output is the PDF. A managed TeX installation may provide an existing format via the `PDFFORMAT` environment variable and the corresponding TEXMF paths.

Mathematical authority: `../PAPER-DRAFT.md`, `../CHUNG-COMPATIBILITY.md` and the corresponding Lean declarations listed on the final page; the stronger terminating separation is `../ChungTerminatingSeparation.lean`. The pedagogical prose does not replace those formal statements.
