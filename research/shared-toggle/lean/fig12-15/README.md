# One toggle switch and two blind lines from four shared-bit primitives

Build two Fig. 15 pairs of Fig. 3(e) primitives: payload P0/P1 and
auxiliary X0/X1. At a ready boundary P0/P1 share the stored bit and
X0/X1 are both solid. Apply Fig. 12 to the P1 switch by merging *its
two actual exits* to X1.line. The P0 switch retains both outputs.
Ports in the table are literal physical entries/exits, not state aliases.

| Source | Destination |
| --- | --- |
| public branch input | P1.line |
| public A | P0.line |
| public B | X0.line |
| P0.line out | P1.switch |
| P1.line out | P0.switch |
| P0.switch old 0 / old 1 | public old 0 / old 1, distinct |
| both P1.switch exits | X1.line, merge |
| X0.line out | X1.switch |
| X1.line out | X0.switch |
| X0.switch old solid / dashed | X0.line / public B |
| X1.switch old solid / dashed | P0.line / public A |

A traverses P0.line, P1.switch, X1.line, X0.switch, X0.line, X1.switch.
B traverses X0.line, X1.switch, P0.line, P1.switch, X1.line, X0.switch.
The branch traverses P1.line and P0.switch. Either payload pair is
complemented and the auxiliary restored; none of the intermediate states
are treated as ready. A/B do not need a state-dependent injection port.

Here branch is **read-and-toggle**, not nondestructive read. The two
blind lines are logically independently addressed, not separate bits.
Each step applies the local old-state branch or the blind exit of one
physical primitive and flips only that primitive's bit. Lean proves
the terminal result exactly (`transition`) and proves that before
that step every prefix ends at an internal primitive (`noEarlyExit`).
There is no assumed payload transition or black-box call in this model.

Run `lake build` under the pinned Lean 4.24.0. No physical handoff,
crossing, merge, energy, timing, initialization fixture, or manufacture
is proved. Shared-state sequencing after a successful boundary follows
by reapplying the contract; an interrupted call is not assumed reusable.
This is a small step toward Fig. 13–14, not those figures or universality.
