# Von-Marble — UMC Stack Student, Volume 01
Living edition 0.2, 25 December 2026.

Pinned base: VTech 4fac0cf3b1f9212f0f02c173bac342e6f7508ca2; the separate Marbly-8 gate is c751a9b34fa535dce3db650bf7333e9c00191484. This first vertical slice is the four-opcode bit ISA, not Marbly-8. It is not a proof of general C compilation or stock-kit assembly.

## Reproduce
From research/vtech/lab/vertical-slices, run `node --test test-bit.mjs` (writes bit-receipt.json), then `node emit-bit-lean.mjs` (writes BitFlipData.lean). Compile the locked existing Lean imports through FullImportInitialization.lean, then BitFlipData.lean, CheckBitFlip.lean and BitFlipAudit.lean with Lean 4.24.0 and the corresponding LEAN_PATH. The executable checker accepts all eight receipts; the general soundness/native-refinement theorems are kernel-checked. Concrete kernel reduction via `by decide` did not finish: process killed; do not count it as a theorem. No new axioms, sorry, or unchecked acceptance are introduced.

The PDF generator consumes bit-receipt.json. It uses Python ReportLab and the Lora, Inter and DM Mono TTFs (adjust the font directory for the local installation). Run `python make_booklet.py` in this directory. A frozen PDF is included.

## Qualification
Semantic execution through the three adjacent compilers and four independent interpreters passed all four inputs, four architecture strategies, five schedules, and 13 named tests. The native one-barrel model is conditional; the fitted physical backend remains unqualified. Boundary tests check state and traces, not merely final output. No stock physics claim.

Next: produce an appropriate efficient, kernel-checkable certificate format, then advance to one small circuit and refactor common abstractions only when supported by each vertical slice. Do not skip compiler boundaries.
