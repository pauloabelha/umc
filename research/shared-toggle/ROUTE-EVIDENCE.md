# Paired toggle switches: ideal route evidence

Baseline: UMC 15acd04af8b08935445ec867f56fbfa06d958d6a.
Reference: Ani et al., *Trains, Games, and Complexity*, Fig. 15, using Fig. 3(e).

The state bit is duplicated across two instances of the **same** ideal primitive.
A line passage flips a bit and takes its unbranched exit. A switch passage takes
the exit for the old bit and flips it. From external A, start on B's line;
its exit goes straight to A's switch. From external B, reverse roles. The output
component is the caller, and its output label is the old bit. At the public
exit both copies have flipped and are again equal. Between the two passages
they disagree intentionally. Running while the operation is unfinished is not
admitted.

Prediction for initial 0 and calls A, A, B: A/zero, A/one, B/zero; final both
1. Each call uses two local transitions. The marble is manually reintroduced by
the test harness at the next caller only after exit, not recirculated by a lift.
Longer proof uses induction on calls; this is not an incrementer, arbitrary
program, or demonstration of computational universality.

Break either bridge: the corresponding caller now exits through the other
component's lineOut, not any public output, and the two stored bits disagree.
The generic semantic simulator emits an exit event even for a disconnected
port; interpreting every exit as success would be a bug.

The layout only supplies ideal coincident port frames to Circuit. This primitive
is explicitly unsupported for physics; requesting bodies throws. No collision
geometry, motor, timing qualification, manufacturability, cost or physical
reliability is established. The next step is to realize and qualify the two
passages against the same truth table and then qualify connected handoffs.

Reproduce with `node --test tests/paired-toggle-switches.test.js` (no npm
dependencies required for these route tests).
