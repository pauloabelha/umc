# One powered seam in the shared-switch room

The fixed elaborated shared-switch room has 20 directed connections.
The existing generic logical routing plan puts a powered ascent on every
connection. That is not necessary **at the level of a height-only
relaxation**. Assign each abstract node an integer height. Each passive
link must strictly descend (at least one abstract level), and a powered
link may restore height. All links and merge instances remain present.

Two cycles in the exact graph give a particularly short proof:

- Control return: B → X → C → merge0 → merge2 → merge3 → B.
- Helper/data return: B → X → H → merge4 → D → S1 → merge3 → B.

A passive directed cycle would have strictly decreasing heights all the
way back to its start. Consequently any **single** powered link must hit
both cycles. Their intersection is exactly link 8 (merge3.out → B.in)
and link 12 (B.out → X.in). Explicit integer height assignments show
that making either link powered really does suffice for all 19 other
links to descend. There is no zero-powered solution.

Moreover either seam must gain at least eight abstract levels: the
actual eight-edge return chain B → X → H → merge4 → D → S0 → merge1 →
merge2 → merge3 reaches the upstream side of link 8. Rotating the same
chain through link 8 gives the eight downhill edges between the ends
of link 12. The given assignments meet these lower bounds exactly.

`RoomSingleSeam.lean` gives 11 named, kernel-checked theorems,
including `seam_iff`, `before_gain`, `after_gain` and both sharpness
witnesses. `verify.mjs` independently checks the entire 20-edge Lean
table against the byte-pinned actual room elaborator, then computes
height assignments or detects cycles for every possible single cut.
Exactly two candidates accepted; zero-cut and other 18 candidates
rejected. No new execution geometry, no substitutions, and no stock
component behavior are inferred.

## Design priority and limits

Try the **pre-barrel** seam first in a physical layout search:
the paired release remains downhill directly to the first sorter.
A real lift before the barrel would need to admit both roles without
losing either, support variable arrival order and buffer appropriately.
One powered seam is not necessarily one lift stage. Eight abstract
levels are not millimeters, stock units or a measured energy budget.

No real stock validation or physical simulation follows from this
relaxation. Three stateful lever roles and five mergers in the current
elaboration have no stock part designation. The M-18/M-56 labels
do not certify their contracts. Fixed port offsets, track grades,
supports, noninterference, capacity, rearm and every physical mate
need separate evidence. External circuit feedback is outside this
local cut. Do not replace the current logical viewer with an assembly
of invented shafts or claim this as a buildable circuit.

Reproduce from this directory:

    node verify.mjs | cmp - summary.json
    lean -DwarningAsError=true RoomSingleSeam.lean
    sha256sum -c SHA256SUMS
