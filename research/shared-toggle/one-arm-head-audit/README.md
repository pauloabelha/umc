# The staged Long-to-B connection needs a source of height

The three-lever construction needs a wire from Z's Long exit to Y's B
feed. The staged bench places Y and Z at the same gate elevation. It
releases B with its center 260 mm above the gate datum, from rest. The
bench moves the body there; its transport is not part of the proof.

We replayed all 66 three-lever bench rows from revision 53ec1d0, adding
only a read of the marble's angular velocity. Removing that observer
field reproduces the upstream raw SHA-256 and independent score exactly.
There are 64 Z Long exits followed by YB, 16 per rate and initial state.
For each, use the larger of the two bracketing snapshot heads
H = y + (|v|² + r² |ω|²)/(2g). The conservative moment bound is I ≤ mr²;
it credits even more rotational energy than the model's solid sphere.
Convexity bounds the interpolated crossing by the larger endpoint.
All lengths use the simulation's physical datum, not lattice coordinates.

The most favorable measured head is −184.596 mm. Reaching the demonstrated
+260 mm B staging condition at the same elevation needs at least
444.596 mm of additional head even if a passive track perfectly
recovers all available translation and spin. This is a necessary energy
condition, not a lift specification. Friction, capture and limited
clearance can only add requirements if all intermediate connections
are fixed and passive.

This result rules out closing this exact-height seam with inert rails
alone at these observed outputs. It does not rule out a lower but
behaviorally equivalent feed, lower Y, a powered lift, or a different
embedding. No stock part, customer hardware, autonomous loop or
reliability claim follows. The natural next design question is whether
a lower reachable feed still satisfies both receiver cases at Y, before
spending several lifts to reproduce the staged height.

From this directory, with a checkout containing the pinned commit and
installed Rapier dependencies:

    ./replay.sh /path/to/umc | cmp - receipt.json

The observer patches run in a temporary Git archive. No production
code is modified. Original trace projection is required on every replay.
