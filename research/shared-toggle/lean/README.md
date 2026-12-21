# Abstract verification of the two-caller toggle switch

This formalization covers the two copies of the shared-memory switch/line
in [Ani et al., Figure 15](https://arxiv.org/abs/2005.03192), not a physical
build or universality theorem. When both latches contain the same bit, a
caller first traverses the other latch's line, then its own switch. It exits
on its own caller channel labeled by the old common bit. The two latch
bits disagree during the call but both hold the new bit at its boundary.

## The switch in the full construction

[`Ports.lean`](Ports.lean) proves `UMCFormal.step_primitive` for every
wiring, port and store of the [two universality proofs](../universality/README.md).
[`Abelian.lean`](Abelian.lean) proves `SingleInlet.serial_exchange` and
`SingleInlet.no_implementation`. Independent elements whose output depends
only on local visit count cannot realize this latch. See the
[proof and hardware test](../STOCK.md). [`Forced.lean`](Forced.lean)
extends the obstruction to forced side entrances when every departure
on a given side has the same continuation and leaves the same bit.
The [lane design](../transverse/README.md) breaks precisely that
continuation assumption. These files build with this package,
which reads `Core.lean` and `Neighbor.lean` from their sibling directories.

## From a lever to binary addition

[`Lever.lean`](Lever.lean) models the reported ordinary drop. The marble
follows the lever to its new side. Encoding the resting position by the
next exit, `Lever.switch` recovers the primitive and `Lever.graph_step`
recovers its actual graph transition. `Lever.increment_exact` proves
that the updated value plus the overflow times 2 to the bank width equals
the original value plus one. No second entrance is assumed. Run
`node --test ../../../tests/lever-orientation.test.js` from this directory
to check the simulated motion independently.

## Independent alternating switches

The [visit bound](Visits.lean) and [finite arrival certificates](SwitchingFlow.lean)
use the single-inlet semantics of `Abelian.lean`. These supplementary
results are independent of the [positive one-arm proofs](../universality/OneArmNetwork.lean).
Their separate Lake build reports dependencies including `Classical.choice`
for the existence statements. The positive universality audit still
permits only `propext` and `Quot.sound`.

## Reproduce

Use Lean 4.24.0 (pinned in `lean-toolchain`) and Python 3:

    lake build
    set -o pipefail
    lake env lean --run Trace.lean | python3 check_trace.py
    bash check_route.sh  # optional path to UMC checkout as first argument

The audit is emitted on compilation. No third-party Lean library is required.
The Python trace check independently enumerates the table and wiring.
The route check compares exact CSV output with the repository's own
SemanticExecution for both starting bits and all 127 words of length 0–6.
This is bounded executable correspondence, not a proof of JavaScript
correctness, a browser UI test, or physics evidence.

## Declarations

- `primitive`: shared switch/line local semantics.
- `tick`: elementary movement on the Fig. 15 circuit.
- `call_contract`: exact two-tick boundary behavior with an intermediate
  nonboundary, correct caller, preflip output, and restored coherence.
- `calls_refine_ideal`: every finite caller sequence agrees with the ideal
  common bit. The sequence determines when and which entry is supplied,
  not internal routing. No precomputed alternation is required.
- `common_read_requires_coherence`: if both possible callers would see
  the same old bit, the two concrete latches must start in agreement.
- `cut_entry_stops`: deleting a caller's entrance prevents its first
  primitive transit; there is no rescue by an observer.

## Separate single-storage witness from the bounded search

Build the base library and run `lake env lean SharedIncrement.lean`.
The proof is in `UMCFormal.SharedIncrement`: three local transits per call,
one change to M, correct return, and clean reusable latch under arbitrary
orders. The cut case is a failed call, not a transactional rollback. The
build log records the individual axiom audits.
