# Whole-cell port contract

A position in the UMC machine is an integer triple. A port names the
occupied cell, one exposed face, and whether a marble enters or exits.
An exit can connect to an entrance on the neighboring cell's opposite
face. The same logic applies after a quarter-turn or translation. The
component's passage duration and the marble's cell during that duration
are semantic data, not inferred from the coordinates used to draw it.

There is no numerical physical side length in this model. A fixture may
assign a side length and a continuous opening geometry to implement a
named face. A matching face is necessary, not sufficient, for that
fixture to pass a ball. Use the ball diameter as the engineering starting
point and measure clearance on a straight piece and a joint before
choosing any minimum unit for a kit.

The present production adapter in `src/lattice.js` still derives
physical ports from whole/half-cell geometric anchors. That is legacy
fixture geometry, not the new port identity. For migration, declare
the actual reader's owning cell and face explicitly and store its
existing anchor only in the physical mapping. Do not floor the old
coordinates to invent a semantic owner: its existing inlet anchor
is on the intersection of two grid planes. Do not rescale archived
experiments. This prototype does not yet replace the production adapter,
declare a timed internal route, or prove physical return.

Run from the repo root: `node --test research/shared-toggle/whole-cell-ports/ports.test.mjs`.

## Implementation in the simulator

The additive implementation keeps the same three existing layers.
A reusable `Component` stores integer cell extents, port faces and
optional named cell routes, each declaring its entry and exit alongside a separate physical
mechanism factory. A `Composition` stores the recursive grouping of
the placed instances. A `Circuit` validates neighbors and exposes
`describeAssembly` for inspection of reserved cells, named ports and
mechanism geometry, including nested shapes. Its physical fixture
scale can be chosen independently of the marble; inspection rejects
a supplied diameter at least as large as the realized cell side.
Passing that inequality does not qualify a physical passage.

A semantic cross returns its branch, state and optionally a route ID.
Distinct routes can use the same pair of ports. The semantic backend
uses the same events as before. It caches each
rotated cell route per instance, stores a reference per visit, and
binary-searches its declared stage starts for a time query. No cell
events, mesh generation or contact solver are needed. Stage weights
in ticks partition the component's semantic passage duration using
half-open intervals; they are time weights, never fractions of a
cell. If a declared route waits for a stateful component, its waiting
position is the entry cell in this semantic model, not a demonstrated
physical queue. At a handoff the receiver owns the marble at the
boundary time. Missing routes are reported as unknown inside,
not guessed from two anchors. The reader's whole-cell face mappings
are now explicit; its interior timing is still unqualified.

Run `node --test tests/cell-execution.test.js` for read-only inspection,
stage boundaries, serialized reuse, rotation, and handoffs without
loading physical geometry in the semantic engine.

The TGate now declares the face and its physical attachment frame under
one port name. `Circuit.port` resolves that name for both backends.
Semantic execution uses it for its entry location; the collision
observer attaches the same exit-face identity after observing a
crossing. The [independence regression](../../../tests/semantic/shared-assembly.test.js)
intentionally presents the observer with a synthetic crossing opposite
the nominal branch. It must report what the samples show, not repair
the discrepancy with a semantic prediction. This does not qualify the
old endpoint-based aperture rule for a closed return.
