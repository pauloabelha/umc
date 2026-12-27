# Constructive 3D routing, conditional on real transport parts

This is a centreline result, not a stock VTech proof. After inserting
binary merges for fan-in, each point-to-point edge owns two distinct
integer x socket columns at z=0. The outward leg lies on y+z=H; the
inward leg on y=z+4. Each connection owns a unique positive z lane; its
crossing segment descends between those surfaces. Unique columns, unique
lanes and strict surface separation prevent centreline intersection.
DepthLanes.lean formalizes this separation, establishes endpoints and
unit downward/horizontal progression, and checks that all individual
route segments lie in their region. No custom axioms or sorry. Reproduce
with Lean 4.24.0: lean -DwarningAsError=true DepthLanes.lean.

The JS compiler in ../lab/vtech-layout.mjs factors each multi-input
destination into explicit binary merges and validates every original
wire by chasing those merge outputs; then it emits compressed integer
segments. The older height-band construction is preserved. The
depth-lane construction dramatically shrinks height and energy budget
but is still extravagant: for the 944-site CPU, height-band extent
37,768 × 47,021,557 × 5 vs depth-lane 37,768 × 56,317 × 15,105 cells.
This is not an optimized physical fit or an actual parts bill. Each
site needs the same real switch contract and 5 oriented socket adapters,
with powered lift, descending ramps, compatible merges, reliable catches,
support and clearance. Physical-ready is false until they are qualified.
The one-marble model excludes interference from local helper marbles;
the latter have separate room contracts, not shared arbitrary tracks.

User workbench connects MarbleC, Marbly, UMC and this conditional export.
Source and assembly compile independently of geometry. A Marbly edit
invalidates source variable correspondence. Fixed topology fingerprint is
independent of loaded program; ROM bit image is explicit, the local S/L
rule never reads the source or assembly. The export contains original
initial retained bits and the topology with unresolved contracts, not
fabricated VTech meshes. Physical UMC intentionally disabled.

## Reused lanes and optimality for a fixed x-placement

`ReusedDepthLanes.lean` restricts the original region to the wire's closed
x span. All seven existing integer-cell segment families belong to this
bounded region. The `reused_disjoint` theorem reduces the different-lane
case to the original theorem and the shared-lane case to strictly disjoint
x spans; `gap_separated` covers the allocator's four-cell gap. This is
not a finite-width rail-clearance theorem.

The independent `cut_lower_bound` theorem proves that any collection
of compatible padded intervals [lo,hi+4) sharing a cut needs distinct
lane IDs, hence at least as many lanes as intervals present. The proof
uses pairwise incompatibility and a finite list-cardinality argument.
For the sorted first-fit allocator, opening a fresh lane means each
previous lane still has an interval open at the new start; this is the
usual interval-partitioning tightness argument. The allocator's concrete
witnesses are independently checked by `lab/test-lane-cut.mjs` rather
than asserted as a Lean-verified implementation. The theorem's
hypotheses are explicit and can be applied to other orderings.

Lean 4.24: `LEAN_PATH=. lean -DwarningAsError=true -o DepthLanes.olean DepthLanes.lean`,
then `LEAN_PATH=. lean -DwarningAsError=true ReusedDepthLanes.lean`.
The checked standard axiom footprint is in reused-lean-receipt.txt.

## Single powered return: height budget

[Two-bit adder height relaxation](evidence/single-return-height-2026-12-25/README.md): exact source-derived functional traces, two unary-stack contractions, a closed-walk potential theorem and a verified 38-cell minimum in the stated model. Not a fitted physical assembly.

## Height-potential transformations and compact gain

[Two- and three-bit adder height morphisms](evidence/height-morphisms-2026-12-25/README.md): zero-slack depth transformations, optimal installed gain and anchor span, source-bound replay and a compositional max-plus law. Model only; no fitted stock claim.

### Local shared-switch room: one powered seam, not twenty (height-only)
[Exact local graph reduction](evidence/local-room-single-seam-2026-12-26/README.md):
two cycles intersect at just links 8 and 12. Either single powered seam
suffices, and a strict integer downhill return chain forces eight
abstract levels of gain. Eleven named Lean theorems and independent
20-cut replay; physical placements, stock lifts, capacity and fits
remain open.

### Local seam traffic: count tokens rather than visual highlights

[Role-preserving seam audit](evidence/local-room-seam-traffic-2026-12-26/README.md):
560 distinct terminal paths, 1,732 prefix flow checks, and three
conservation lemmas. At settled boundaries both cuts carry four marbles
per Blind call; the before-barrel seam defers a helper return at some
first exits. Highlighting the paired release once cannot count the
two transported marbles. Conditional model only.

## Small fixed-wire counters (logical evidence; stock mechanics open)

The following experiments concern L2 ideal shared switches and L1 conditional
discrete barrel-room behavior. They do not change the locked CPU or claim
L0 physical qualification.

- [Two-switch modular INC/DEC](evidence/bidirectional-minimality-2026-12-26/README.md):
  shared memory, one fixed geometry, no separate wrap report.
- [One-wrap flag](evidence/one-wrap-flag-2026-12-26/README.md):
  three-switch construction; underflow is reported but the modular result
  is not restored to zero.
- [Four-switch guarded DECJZ](evidence/guarded-decjz-2026-12-26/README.md):
  preserves the old zero and reports a distinct Zero outlet; INC uses
  a common Normal terminal and wraps silently.
- [Fixed countdown](evidence/countdown-2026-12-26/README.md):
  normal decrement outcomes feed back into the same DECJZ entry; the
  unchanged Zero route alone stops the marble. A wrong wire gives
  provable nontermination, with exact finite prefixes and cycle.
- [Continuation at the merge](evidence/merge-marker-2026-12-26/README.md):
  two reachable histories with identical data and next inlet require
  different future outlets. The actual six-switch marker states retain
  the distinction. One marker coordinate is sufficient to predict final
  outlet on the finite canonical reachable set, not a proof of component
  deletion. The exact dependency
  [fixed-wiring-six.mjs](../papers/umc-course/primitives/fixed-wiring-six.mjs)
  is pinned to the main source blob `05d47cc5446db97e2b3a363146ab99eba4b10610`.
- [Bounded four-exit synthesis](evidence/full-four-exits-search-2026-12-26/README.md)
  and [rank-certificate encoding](evidence/ranked-synthesis-2026-12-27/README.md):
  the earlier bounded search found no witness, and the independent
  rank-based solver timed out at four and five switches. The six-switch
  known board is a SAT positive control. Neither timeout proves a new
  lower bound; the generic ranking theorem is not a certified SMT
  translation.

These are research evidence, not a replacement for the canonical FUN
paper, student course, physical qualification or CPU proof snapshot.

### Six-switch four-exit counter: single-wire necessity

[Exact mutation audit](evidence/six-switch-wire-necessity-2026-12-27/README.md):
all 270 legal one-wire replacements fail a canonical request. Each failure
has a wrong terminal, wrong retained state or witnessed cycle; 18 local
Lean certificate checks and 3,240 native prefix replays. This proves local
necessity for the fixed board, not a lower bound on the number of switches
or a qualification of stock mechanics.

### Coordinated two-wire replacements

[Two-wire exhaustive audit](evidence/six-switch-two-wire-2026-12-27/README.md):
none of 34,425 distinct two-wire replacements preserves the canonical
six-switch four-exit contract. Independent integer-pose replay agrees
with the source engine; 1,836 native prefix sample runs. Computational
local error-detection evidence only, not a new Lean-certified bound
or a physical qualification.
