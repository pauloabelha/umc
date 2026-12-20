# Two-control test tape cell

This is one concrete table instance, **not** arbitrary table synthesis.
A physical incoming lane encodes machine state. Use the existing
six-primitive nondestructive-read circuit without any internal rewiring:

* Incoming q0 connects to that circuit's read entry. A read-0 exit
  connects to the previous cell's q1 lane; read-1 connects to the next
  cell's q0 lane. This does not change the stored symbol.
* Incoming q1 connects to that circuit's independent toggle entry.
  Its only exit connects to the next cell's q1 lane. This complements
  the stored symbol.

| Incoming | Old symbol | New symbol | Next control | Direction | Transits |
| --- | ---: | ---: | --- | --- | ---: |
| q0 | 0 | 0 | q1 | left | 12 |
| q0 | 1 | 1 | q0 | right | 8 |
| q1 | 0 | 1 | q1 | right | 10 |
| q1 | 1 | 0 | q1 | right | 10 |

The table in Lean is an independent specification. Execution uses
the six-primitive fixed wiring from NondestructiveRead.lean. The
output map is an annotation of three fixed next-cell connector labels,
not a decoder in the route. Both calls start at distinct ports
but visit the same two payload storage primitives. The Ready-state
proof accounts for all six bits, not just the decoded value. The
first-boundary proof excludes early output even when the read
temporarily changes the stored symbol.

Run `lake build` under Lean 4.24.0. For standalone reproducibility
this package vendors the preceding proof unchanged. The Lean model
does not yet connect two cell instances, realize transport or edge
overflow via wires, mechanically validate the gate, or support a full
universal interpreter. Arbitrary-table synthesis still needs enough
independent symbol-read and write entries to encode each control case.
