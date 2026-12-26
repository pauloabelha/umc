# Pointwise receipt projection

This module extends the finite bit-slice checker without changing the
program, emitted circuit, runtime, or VTech model. For any accepted
literal event replay, a site's final optional state is exactly the
projection of its chronological local writes. Untouched-site framing
and restoration of touched auxiliary sites are corollaries. Projection
composes over concatenation, permitting independent small chunks.

## Reproduction

Compile the pinned FullImportInitialization dependency closure and
BitFlipData.lean as for the parent slice. With those OLean modules on
LEAN_PATH and using Lean 4.24.0 from this directory:

    lean -DwarningAsError=true -o ReceiptFrame.olean ReceiptFrame.lean
    LEAN_PATH=.:$LEAN_PATH lean -DwarningAsError=true CheckFrame.lean

Six audited theorems, standard axioms only. Executable checks cover
8 receipts x 136 sites = 1,088 endpoints, including 880 untouched-site
checks (92 + 128 per input pair). Exactly two switch states change
during each flip receipt and none during HALT. A mutation of an
untouched expected site is rejected. The projection checker alone does
NOT verify actual route, old-state witness, boundary, or scheduler:
these obligations remain with the existing replay checker and adapter.
Concrete kernel acceptance of the full bit receipts remains open.
The bounded rfl probes terminated with exit 139 under a 2.5 GB virtual
memory cap; this is not evidence of a logical contradiction or of
intrinsic kernel complexity. No stock physical qualification.
