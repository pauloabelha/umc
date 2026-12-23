# Native Bickford: observable refinement and concrete checks

This note extends [the independent native tape-cell reconstruction](BICKFORD-REFINEMENT.md).
It is not the missing original 2014 netlist.

## Actual visited switch transitions

`BickfordSchema.advance` exposes one native double-switch crossing per
step while the marble is in a ring, or a separately counted static wire
event at a ring exit. It does not invoke the completed-cell evaluator.
The `ring_prefix` theorem proves that every primitive prefix is really
executed; `cell_firstExit` proves its first external result.

With τ = 9n+8 native switch crossings per 3n-mouth ring, a completed
cell has τ+1 route events if the bit changes, otherwise 2τ+2. The added
events are fixed exit/reentry wires, not switch crossings.

`boardAdvance` adds one dispatch and one neighbor/terminal wire event.
The active ring is removed from the passive store; there is no duplicate
mutable copy of that ring. A whole machine transaction has τ+3 route
events if the bit changes, or 2τ+4 otherwise. A halt specified by an
absent source instruction preserves the bit by the second visit
(`haltTable_noWrite`).

`board_firstExit` proves the first next ready board state;
`board_simulation` instantiates Common.Simulation. The proof counts
local crossings and explicit wire hops, not seconds or energy.
`board_ready_reflect`, `primitive_halt_iff`, and
`primitive_capacity_iff` reflect ready native paths and their logical
results. This avoids arbitrarily normalizing a cyclic cursor.

## Observable convergence

`BickfordObservable.refinement` is an instance of the shared
Observable.Refinement abstraction, using the actual primitive/wire
executor and the ready-state relation. The implementation decodes the
retained blue bit of each physical ring; it does not read a parallel
logical tape. A missing ring produces no decoded result. On related
ready states all sites of a ring agree, as already established by the
native invariant. The output observer is not an independent validator
of arbitrary malformed off-invariant switch states.

The result type explicitly separates:

- Halt: final head and entire tape.
- Capacity: final valid head, requested unavailable destination, and
  entire tape after the attempted write.
- No observation: ongoing transaction or ordinary running checkpoint.

`observation_iff` instantiates the common bidirectional observation
theorem for every finite run. This is the same proof interface without
forcing Bickford's rotations into Pitt's representation.

## Concrete comparison and netlist certificate

`BickfordExample` replays Pitt's three-state unary-erasure example with
the same head (1), initial tape 010, and three cells. Four moving
instructions and the final halt use 315 double-switch crossings and
19 route-only events, 334 events total. The observed tape is 000 and
the head is 1. An extra event after halt fails; reducing width to two
cells produces capacity rather than halt after the first instruction.
The board uses 108 double-switch sites, excluding passive wires and lifts.

Pitt's analogous source example counts 24 protocol phases and 10
marbles, not double-switch crossings. The outcomes and source semantics
can be compared; the operation-count units cannot be equated.

For a separate executable check, `BickfordExample.Flat.document`
flattens one 36-site three-state cell into the common Certificate
transition-table/wire format. All six (state, bit) inputs reach exactly
the advertised output, with the complete physical state and visit count
checked by the kernel. Cutting one helper return output to a distinct
fault rail makes the certificate fail. The finite certificate is not a
parametric full-netlist correspondence or a mechanical test.

## Reproduction

```sh
lake env lean BickfordSchema.lean
lake env lean BickfordExample.lean
lake env lean BickfordObservable.lean
```

The named conclusions were checked under Lean 4.24.0. The audited
declarations depend only on standard Lean axioms (propext, Quot.sound).
Unbounded extensible memory, fixed stored-program interpretation,
physical geometry, and power qualification remain separate questions.
