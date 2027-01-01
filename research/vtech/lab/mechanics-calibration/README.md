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
