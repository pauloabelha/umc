# Literal two-cell wiring and revisit

Two copies of the six-primitive test cell have twelve separately
stored internal bits. Connector wires convey public output directly
to the next labelled inlet or a distinct left trap/right overflow
endpoint. Neither evaluator tick contains a machine control
table or scheduler: it applies one primitive step in the currently
occupied cell and follows its fixed output wire.

Original table, initial left q0 and bits 10:

| Primitive steps | Next port | Bits left/right |
|---:|---|---|
| 0 | left q0 | 10 |
| 8 | right q0 | 10 |
| 20 | left q1 | 10 |
| 30 | right q1 | 00 |
| 40 | right overflow | 01 |

This reproduces a back-crossing before the writes, and the right
cell is revisited after writing the left. All sixteen local start
cases agree with the independent executable oracle, including
commits at the boundary. Unlike the earlier abstract capacity model
this assembly writes before hitting a missing neighbor; it does
not claim atomic rejection on overflow. The left trap also differs
from the abstract tape's saturated move and is not equated to it.

## Separate feedback variant

Change only the left cell's toggle exit from right q1 to right q0.
The original theorem and wiring remain unchanged. In the variant
start left q1 with bits 00. Primitive steps 10, 22, and 32 give
right q0/10, left q1/10, and right q0/00 respectively. This writes
the left cell, revisits the same left storage, then writes it
again with no reset. It is one small concrete loop, not an arbitrary
transition table or a universal interpreter.

Run Lean 4.24.0 `lake build`. Every new theorem has an empty axiom
set. The proof is for ideal wires and primitives, not a physical
safe crossing, passive gate, or finite transport layout.
