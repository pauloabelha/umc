# Leaf transport calibration — first four model coupons

The actual catalog's straight track, quarter-turn curve, descending
ramp and ferry elevator were independently integrated with Rapier
0.20.0 at 1/960 s, using the existing inlet fixtures and outlet observer.
For each part, 3 forward speeds (.15,.4,.8 m/s) × 3 lateral offsets
(−5,0,+5 mm) × 2 initial spin modes (zero or ideal rolling) = 18 trials.
The fixture is the catalog's internal admission position, not an
upstream stock seam. Material/mass/radius are unchanged model
parameters. These are not calibrated actual VTech parts.

Raw rows contain inlet and terminal position, translational velocity,
spin, time, observed exit and failure. A power-producing elevator is
not subjected to a passive loss law. Its negative apparent loss is
a result of energy supplied by the drive, not a violation of conservation.

| Model | Exit | Held-out .4 m/s exits | Held-out head-gain in development extrema |
|---|---:|---:|---:|
| straight track | 18/18 | 6/6 | 3/6 |
| curve | 17/18 | 6/6 | 6/6 |
| ramp | 18/18 | 6/6 | 6/6 |
| ferry | 18/18 | 6/6 | 6/6 |

The .15 and .8 rows furnish the empirical development extrema; .4
is an unfitted interpolation check. The straight track's apparent
loss interval missed all 6 held-out cases, despite successful exits.
Even simple paths need an input-dependent model or wider justified
envelopes. The curve escape remains in the receipts. No interpolation
guarantee, reliability estimate, proof or calibrated physical contract
is inferred. Powered phase, readiness, true boundary capture, B/C
material differences, barrel, sorter, merge and M-08 physical state
need separate coupons.

Reproduce from the root:
```sh
node research/vtech/lab/mechanics-calibration/transport.mjs | gzip -n > /tmp/transport-replay.jsonl.gz
node research/vtech/lab/mechanics-calibration/summarize.mjs
```

## Using the recorded releases

The default geometries publish a partial physical transition through
[`Component.timed()`](../../../../COMPONENTS.md). The four profiles share
a [transfer function](../../../../src/mechanics/sampled-transfer.js).
Each trial uses the nominal 5 g sphere with radius 11 mm at reference scale.
B and C retain their identities and use the same sphere. The estimates do
not distinguish their material physics. The position, velocity and spin
must match the release family in local coordinates. Frame conversion
supports translated and yawed placements.

Exact trials reproduce the recorded outcome, including the curve escape.
An intermediate speed needs two successful adjacent samples at the same
offset and spin mode. The model interpolates exit position, velocity and
spin linearly in speed. It uses reciprocal speed for transit time on level
paths and speed on the ramp. The elevator accepts only original trials at
time zero in a fresh state. An empty relation denotes an inadmissible
arrival. The network preserves that status. A missing transfer or seam
fails at binding. The isolated releases provide no evidence for a passive
connection between two guides.

To check interpolation separately, remove all 0.4 m/s rows and predict
those inputs from the two remaining speeds. The maxima below cover only
the cases where the model made a prediction. Velocity and spin errors
are Euclidean norms. This is a retrospective check in one simulator.

| Geometry | Predicted at 0.4 m/s | Time error (ms) | Velocity error (m/s) | Spin error (rad/s) |
| --- | ---: | ---: | ---: | ---: |
| Straight | 6/6 | 24.60 | 0.0063 | 1.465 |
| Curve | 5/6 | 20.83 | 0.0052 | 1.005 |
| Ramp | 6/6 | 29.57 | 0.0251 | 0.994 |
| Ferry | 0/6 | — | — | — |

The curve has one failed upper endpoint. The elevator has no phase
interpolation. Rebuild and check the table with the following commands.

```sh
node research/vtech/lab/mechanics-calibration/publish.mjs > src/mechanics/samples.js
node research/vtech/lab/mechanics-calibration/validate.mjs
node --test tests/mechanical-samples.test.js
```
