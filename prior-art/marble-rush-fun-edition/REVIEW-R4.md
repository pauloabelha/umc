# Revision 4: stronger independent lower bounds and older mechanical precedents

A new theorem closes the unresolved four-sorter/one-phase question of R3.
No upper bound on sorter count or particular data-lever outputs is required
for failure of a one-phase through protocol. See
`research/shared-toggle/one-barrel/onephase-audit/README.md` for the formal
hypotheses, kernel declaration map and independent macro sanity check
(16 maps, 8 terminate for both inputs, 1 computes complement for both,
zero survive opposite-input replay). The exact topology and event law are
the same actual Step semantics as the earlier project proof.

A separate AI proof critic checked the declarations, including the finite
helper-return and transitive accessibility induction, outlet relabeling,
and all local replay conditions. No defect was found. This is not an
external referee report. The new theorem does not assume D→L/R; the separate
three-sorter result does. Multiple barrels, extra helpers, different
initialization, extra retained state and timing constraints are not covered.
The commercial part candidate remains unqualified.

## New historical sources checked

1. Miles A. Libbey, US 3,006,082 (31 Oct 1961), Educational device for teaching
   binary computation, Fig.12 and description, claim 12:
   https://patents.google.com/patent/US3006082A/en .
   Original sheet 4: https://patentimages.storage.googleapis.com/c2/00/07/eebbf2c5a74460/US3006082.pdf#page=4 .
   The gravity-fed rocker has 2 inlets, 4 outlets and one retained state:
   A/old0→C,next0; A/old1→D,next0; B/old0→F,next1;
   B/old1→E,next1. These are paired opposite set switches, not S/L.
   The state alternates indefinitely under A/B, each input is nontrivial,
   outputs are disjoint and the gadget is deterministic. Ani et al.
   Corollary 2.10 applies to its ideal port-graph law, hence it can simulate
   the shared switch with arbitrary reliable wiring.
   This is our consequence of the published theorem, not a universality
   claim by Libbey or a qualification of actual hardware. The patent's
   multi-inlet rocker is not an admitted ordinary single-mouth component
   in our model.
2. James L. Divilbiss, US 3,403,459 (1 Oct 1968), Toy mechanical computer,
   Figs.1–2 and description: https://patents.google.com/patent/US3403459A/en .
   One ball is held in a counterweighted receptacle, two tip and route the
   first ball to discard and second to carry. The subtraction protocol
   requires operand complement and end correction; it is not the one-marble
   independent decrement interface ruled out by the paper's inventory bound.
   This is an older threshold-release precedent than the MoMath Marbinary
   Counter, not a two-material shared-memory protocol.
3. George F. Schutte, US 4,006,344 (1977),
   https://patents.google.com/patent/US4006344A/en , uses manually moved
   relative plates and complemented inputs. No autonomous one-token +/- call
   contract implied. Kept in audit rather than overloading the paper.

Literature comparison in R3 remains unchanged apart from these additions.
No novelty claimed for shared-state rockers, paired materials, rendezvous,
token feedback, or universal compilers in general. The narrower synthesis
from a specific restricted toy vocabulary and the exact component-wise
lower bound are the substantive claims. No priority or acceptance guarantee.

## FUN-specific editorial cross-check

Read the actual published FUN papers, not just search abstracts:

- Demaine, Grosof, Lynch, Rudoy (FUN 2018), section 2 and theorem 7.4:
  https://doi.org/10.4230/LIPIcs.FUN.2018.18. The crucial move is defining
  gadget equivalence and identifying the exact restricted class for which
  a minimality result holds. Our replacement is first-exit equivalence
  with an explicit readiness invariant; our lower bound is not their
  reversible gadget classification.
- Almanza, Leucci, Panconesi (FUN 2016), sections 2–3:
  https://doi.org/10.4230/LIPIcs.FUN.2016.2; same authors (FUN 2018),
  sections 2–3: https://doi.org/10.4230/LIPIcs.FUN.2018.4.
  Colored trains are split, merged, and recolored on a synchronous grid.
  Layout existence and verification are distinct problems. Neither result
  establishes our asynchronous conservation or replacement theorem.
- Abel and Hendrickson (FUN 2024), sections 1.2–1.3:
  https://doi.org/10.4230/LIPIcs.FUN.2024.1. The authors explicitly
  distinguish the game's actual per-cell cap from the mathematical
  unbounded-object variant. We likewise identify the resource that grows,
  without transferring the theorem to the unmodified physical toy.

The revised related-work section organizes comparisons by primitive storage,
unbounded resource and behavioral replacement. It gives precise credit for
the known S/L gadget and rendezvous, then identifies the new restricted
realization and component-wise bound. This is a comparison of claims, not
a claim that citation breadth alone establishes originality.
