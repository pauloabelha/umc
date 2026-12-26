# Universal Marble Computer — Student Edition

68 pages, 52 lessons. The first chapters build a retained bit, feedback, gates, counters and a two-bit adder from explicitly identified model components. The later chapters derive shared memory, the inventory obstruction and seven-site room, and explain the two ideal universality proofs and the compiler stack. Appendices give every crossing and wire of the independently tested bit slice and the exact marker netlist. Physical model qualification remains open. This didactic edition is not the FUN submission and does not replace the research manuscripts.

Reproduce by running `python build.py` in this directory with ReportLab, DejaVu fonts and Inter (adjust font paths locally). The script reads the adjacent lab/vertical-slices/BitFlipData.lean, verifies each of 110 events from its 408 wire entries, and generates the PDF. Images are previously source-derived adder/circuit model renders. See Appendix C for pinned sources. All 68 pages visually reviewed; all five ten-site marker operations independently replayed. No physical success claim.

The student book is staged, not yet on main. Preserve the separate prior booklet and source papers.

## Revision note

The staged second revision clarifies on page 55 that Marbly-8 uses fixed wiring with a separately loadable 16-word Harvard ROM image, not hardwired program edges. This is supported by the pinned [Marbly-8 model description](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/MARBLY8.md) and [loader](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/marbly8.mjs#L145-L154). Page 51 expands the worked example of a repeated visit to site 24. Independent PDF text comparison confirms only those two pages changed; both were visually inspected. The first delivered edition remains separate.
