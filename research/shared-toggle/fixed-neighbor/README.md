# Fixed-wire neighbor substitution for the checked Minsky cell

`Neighbor.lean` proves `first_exit_substitution`: assume a global fixed
wire map agrees exactly with the literal source cell graph after replacing
each public output with its specified fixed wire endpoint. If the local
evaluator finds an exit within its fuel, the global single-leaf evaluator
has an equal-length-in-leaf-semantics witness of the same operation
ending at that actual wired endpoint. The relation records that every
proper position is inside the source cell. The same final bank replaces
the source bank, and all other banks remain equal to their starting values.
The fuel-based local function does not retain an exact numerical step
count: the proof witnesses one consistent count within the limit.
Starting inside a source cell implies a positive step count.

`MinskyNeighbor.lean` connects that result to the previously verified
28-arc `cellContract`. For any ready case and arbitrary states elsewhere,
the source writes exactly the expected coherent symbol bank while every
other cell remains untouched. A leaf computes only its branch outlet
from its local old bit and uses the fixed wire with that identity.
There is no instruction-table lookup in the global leaf evaluator.

`Signed.lean` instantiates the ten outputs: L1/L2/L3/L4/L7 and
R2/R5/R6/R7 select the corresponding fixed inlet on the immediately
adjacent signed address; halt is a separate terminal. Signed coordinates
form the inclusive interval [lo,hi]. At the nearest bound, the final source
write commits before a terminal left-overflow or right-overflow outcome.
Those are neither halt nor a saturating move back into the same cell.
The destination has not taken its first leaf step at the recorded exit.
Uses the signed conventions of the prior Python array, not the separate
earlier left-saturating natural-index tape model.

The Lean reference represents flat physical site IDs by (signed cell,
local site), and the transport table as a fixed function from these and
the outlet to one destination. Signed address arithmetic occurs only
in constructing the wiring relation, not as an extra machine operation
between cells. Lean uses switch/line input parities 0/1; the Python flat
evaluator uses 1/0. `compare.py` performs the explicit relabeling and checks
all 14,994 wire destinations (including both bounds and halt) for the
three-address fixture [-1,1] against the prior flat Python compiler.
The comparison is executable evidence, not a Lean proof about Python.

This is a one-cell-to-neighbor/terminal proof for arbitrary signed bounds.
It does not prove a repeated whole-tape simulation theorem, end-to-end
source encoding, universality, or physical collision behavior.

## Reproduction and trust

With Lean 4.24.0, first build the previous cell proofs:
`(cd ../minsky-cell-lean && bash check.sh)`. Then `bash check.sh` here.
The incremental gate took 2.100 s wall, 2.286 s user CPU, 0.295 s
system CPU, exit 0. `embedded_step` uses only Lean's standard
`propext`; the first-exit, frame, signed transaction and boundary
theorems use only `propext` and `Quot.sound`. No `sorryAx`,
`Classical.choice`, or native compiler trust is a dependency.
