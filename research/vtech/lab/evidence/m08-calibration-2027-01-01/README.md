# M-08 nominal model: output and readiness calibration

Pinned main f53fc4e990375e3c4568c26be89e7206e9ac6df4, original
M-08 dynamics blob 2ed31e3d69be9b7c7a606d6eecf732ac291ef1ab,
historical nominal receipt 8f304c61e70d4c16daf9e67eb29a4b23243d2bdd.
Copy this evidence directory into the pinned checkout at
`research/vtech/lab/booklet/m08-calibration`; run `node campaign.mjs`
and `node summarize.mjs` there. The instrumented dynamics copy differs
only by exposing actual SI measurements and allowing inlet velocity/spin.
The prior 24 matching zero-speed records have identical exit,
pose, exit tick and ready tick.

A predeclared sweep: two initial poses, three vertical admission
speeds (0 and .6 m/s development; .3 m/s held-out), three lateral
offsets ±.025 cell and zero, 4 consecutive releases in each world.
No resets between requests. z offset and initial spin fixed zero.
The model uses the existing 5 g sphere, radius .18 cell, scale .06 m.
The entry is the free-drop fixture, **not** an upstream verified
stock inlet. These are only source-pinned model samples.

At the existing outlet plane crossing, measure actual position,
velocity and spin, plus rocker angle/rotation velocity. Observe
the separate readiness boundary (existing hinge settling and minimum
dwell); record raw measurements and all individual results.
No semantic callback controls the marble.

All 72 requests produced the expected alternating outlet and pose
and reached the existing settled readiness condition, across 18 worlds.
But per-pose empirical extrema from the 48 development requests
covered only 10 of 24 held-out joint output vectors (position,
velocity, spin, exit time, ready time): 3/12 from pose 0 and 7/12
from pose 1. Even perfect logical output on these cases does not
justify a composable energy/capture contract. Development extrema
are not certified enclosures; widening them after observing held-out
errors is a new fit and requires a new test. A mechanical release
fixture and stock measurements remain essential.

Next: use explicit conservative model envelopes and independent
offset/velocity/spin holdouts, and measure corresponding downstream
capture ranges. No claim of robustness to arbitrary physical inputs
or reliability of the real VTech M-08 is made.
