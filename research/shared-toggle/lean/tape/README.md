# Conditional tape-capacity bridge

This is a model of a finite left-bounded tape array and deterministic transition
table, not a new marble primitive. Its cell contents and head address are
abstract, and a step is atomic at the abstract checkpoint. Underflow at the
left end stays at zero by definition; right overflow has a distinct outcome
and does not commit a write. The table's absent transition instead denotes halt.

`advance_projects` proves each abstract in-bounds transition preserves
exact projected cell contents, including all unrelated cells. `prefix_fits`
gives a constructive bound: one plus the maximum head position on a legal
finite prefix. Every array at least this large replays the same prefix from
its projection of the source configuration. Start both arrays with the
same finite input followed by blanks to interpret increasing capacity as
appending blank cells. Additional cells during the replay stay unchanged
because writes apply only to the old head. `halt_projects` and
`overflow_projects` distinguish halting from exhaustion.

The next proof obligation is not supplied by this module: build each
table cell from the actual two-entrance one-bit component with a checked
port-level wiring. Specifically, an input carries incoming state to a cell
that holds the tape symbol; the first next public exit after positive finite
local progress must encode the new state and direction, while the cell
holds the written symbol. Then prove adjacent-cell connections and exception
ports implement the array step. The existing two-copy Fig. 15 proof
only verifies a smaller contract; Corollary 2.10 of Ani et al. motivates an
abstract compiler, but is not imported as an axiom. A chosen universal
transition table, effective initialization, output decoder, and transport
are also not established here.

Run `lake build` with the pinned Lean 4.24.0. The module prints the axiom audit.
