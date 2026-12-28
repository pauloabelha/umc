# Barrel–sorter seam: lateral-offset counterexample

The two successful barrel exits have lateral positions near ±0.26 cells.
The previous M56 timing-only experiment injected both at z=0. This
experiment asks whether retaining the magnitude of that lateral separation
would solve the inlet occupancy problem without changing the fixture.

**Not a transport simulation.** Use the same 80 successful M18 pairs,
ordering and time gaps as the timing-only test. For each pair, try the
recorded lateral position and its mirror (unknown relative orientation).
Keep the center's longitudinal and normal position, velocity, zero spin,
field and geometry fixed. Every single launch is also tested alone.
Atomic admission rejects overlap at the actual proposed center; no waiting,
rerouting, reset, or moving an existing ball. A pass requires exactly one
correct receiver crossing within four seconds.

| Result | Centered | Recorded lateral coordinate | Mirrored coordinate |
|---|---:|---:|---:|
| Two matched solo passes | 80/80 | 42/80 | 53/80 |
| Solo marbles correct | 160/160 | 122/160 | 132/160 |
| Complete pair passes | 70/80 | 33/80 | 29/80 |
| Paired marbles admitted | 150/160 | 159/160 | 159/160 |
| Paired marbles correct | 150/160 | 87/160 | 83/160 |
| Occupancy refusals | 10 | 1 | 1 |
| Pair passes, gap ≤ 50 ms | 3/13 | 6/13 | 1/13 |
| Pair passes, gap ≤ 100 ms | 38/48 | 14/48 | 8/48 |

The two lateral mappings remove nine of ten admission refusals, but
routing is substantially worse. In matched solo tests, 37 ordinary
marbles and one metal marble fail with the first mapping; 27 ordinary
and one metal fail with the mirror. In paired tests, 27 and 24 metal
marbles respectively reach the far strip envelope but never cross
the correct receiver. These are observed failures, not a proof of
impossibility for a real connecting track.

The result falsifies the particular strategy “preserve lateral separation
at the existing synthetic inlet.” A genuine seam needs an experimentally
supported connection with an explicit input/output inclusion: measure
both barrel outlet lanes, their port positions and axes, actual connecting
stock rails and clearances, metal/common trajectories at the M56 entrance,
their spin and velocity bounds, and the delivery/rearm behavior for
closely spaced pairs. The model's reduced overlap does not establish this
inclusion. Do not further tune the field from these data alone.

Reproduce from the same model and receipts:
`node research/vtech/lab/m56/test-barrel-lateral-envelope.mjs`.
Raw `receipts/umc-m56-barrel-lateral-envelope.jsonl` contains all 160
pair experiments and their 320 matched solo trials. The old centered
experiment is unchanged except for extracting a shared runner.
