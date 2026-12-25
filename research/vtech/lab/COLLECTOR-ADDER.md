# Connected three-bit adder model

**Status:** complete deterministic component-level execution and exact
modeled port mating; physical stock-kit qualification is open. This is not
a measured VTech assembly, a rigid-body simulation, or a new Lean theorem.

## Architecture and semantics

The three-bit B register and four-bit sum register consist of seven
retained-state toggle models. The sum register is initialized to A.
A control marble decrements B. If the decrement succeeded, it increments
the sum, then returns to the decrement entry through explicit connected
transport. Underflow exits the circuit. Sum overflow is a distinct fault.

After k successful rounds, the sum register represents A+k and B represents
B_initial-k. With 0 ≤ A,B_initial ≤ 7, the sum cannot exceed 14. At
underflow, the B register wraps to 111 while the sum retains A+B_initial.
The result is decoded from the four actual retained switch states, not
computed by the host. This model is a different construction from the
earlier 102-switch ripple adder; its results do not inherit that adder's
Lean certificate.

## One geometry, one execution

- `collector-adder-blueprint.mjs` defines the functional graph, with
  explicit M03/T10 gravity-capture models replacing merge abstractions.
- `collector-source-pattern-housing-plan.json` is the active placement.
  SHA-256: a63306bcc9e1ff60776b6cc90cf2aa19645b4750f2b648bff632bd0a4521d753.
- `collector-adder-machine.mjs` contracts only known explicit transport
  instances and verifies that every resulting chain matches the blueprint.
- `bound-assembly.mjs` owns the immutable part identities and positions,
  state, exact input/output port frames, matched wires, and semantic cursor.
  It rejects missing ports, wrong directions, duplicate edges, unowned
  bodies and disconnected instances. Execution uses Circuit.pass and
  Circuit.next, not coordinates or host arithmetic.
- `bound-scene.mjs` and `collector-view.mjs` project the very same
  model geometry into static part meshes or colored occupied lattice
  cells. No independent layout or empty-air fill. The renderer uses the
  same cursor and actual retained state under both modes.
- `event-path.mjs` interpolates along declared model centerlines when
  available. Unknown interiors display a boundary event, not an invented
  physical trajectory.

The 250 model leaves comprise seven toggles, five M03 bowls, five T10
spirals, 41 individual M09 wheel models, 67 B01 traversal junctions and
125 modeled rails. There are 255 exact frame mates. No direct wheel-to-wheel
or bare rail-to-rail seams occur. The final coarse occupancy screen (0.03 m
cells, both switch poses) found zero nonmating or distant shared pairs.
Coarse occupancy is not a swept-clearance certificate.

## Reproducible checks

From the repository root:

```sh
cd research/vtech/lab
PLAN=collector-source-pattern-housing-plan.json node test-collector-placement-screen.mjs
PLAN=collector-source-pattern-housing-plan.json node test-collector-source-pattern.mjs
PLAN=collector-source-pattern-housing-plan.json node test-collector-topology-mutations.mjs
PLAN=collector-source-pattern-housing-plan.json node test-event-path.mjs
node test-stock-adder-qualification.mjs
node test-structural-stack-planner.mjs
```

| Check | Observed result |
|---|---|
| Inputs × deterministic repetitions | 64 × 10 = 640/640 |
| Explicit model leaf visits | 296,960 |
| Individual wire cuts rejected | 255/255 |
| Individual leaf displacements rejected | 250/250 |
| Preview events checked against actual transitions | 29,696 |
| Centerline / boundary-only events | 22,632 / 7,064 |
| Physics trials | 0 |

The complete local Vite build and a mobile Playwright test also pass
view switching, one-leaf stepping, follow, mid-event pause and 3+5=8,
7+7=14. The visual entry is `collector-adder.html`.

## Qualification and next steps

The evidence directory
[`evidence/collector-adder-2026-12-25/`](evidence/collector-adder-2026-12-25/)
contains placement screens, replay counts, qualification ledgers, and
failed bounded source-pattern routing searches. Files ending in
`.ndjson` retain per-edge search results; exit 124 denotes timeout.
Earlier complete plan files are model-only regression fixtures. The
active model is the housing-aware placement named above.

226 model mates match illustrated component families, but dimensions
are estimates. Nineteen toggle joints depend on an unidentified stock
part; ten M03 dual-feed approaches lack verified capture. A support-column
attempt produced 327 coarse intersections across 100 distinct part pairs.
Adding conservative column keep-outs while routing exposes specific
conflicts rather than introducing a fictional support or transport.
Curved stubs can avoid some local obstructions, but a complete
support-aware route was not found within the bounded search budgets.
This is not an impossibility result.

See [stock qualification](STOCK-QUALIFICATION.md) and
[cross-kit evidence](STOCK-CROSS-KIT-LEADS.md) for the decisive measurement
and test fixtures. The stock-kit claim remains gated on exact part
identity, measured mating frames and channel geometry, support and
swept rolling clearance, dual capture, actual repeated lift/toggle
behavior, supported entry and catchers, and physical execution.

## Live execution log

`collector-trace.mjs` is a read-only observer of the returned, committed
component events. The viewer displays each leaf visit's actual input,
output, old/new state and next destination, and marks DEC completion,
INC completion and terminal underflow/fault using the actual retained
gate exit. A paused preview has not committed and is not logged. No
Marbly program runs in this direct component graph; those labels are
observed component-level boundaries, not fictional assembly opcodes.
The visible list retains the latest 40 rows; the JSON export retains
the complete trace, source placement digest, inputs and event frames.

`node test-collector-trace.mjs` from the lab checks all 64 input pairs:
29,696 exact committed events and 512 observed boundaries, no invented
event, exact continuation and old/new state. The mobile test also checks
step, mid-leaf pause, filtered boundary count, and complete export.
