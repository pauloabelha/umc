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
