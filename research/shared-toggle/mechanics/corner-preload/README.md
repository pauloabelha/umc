# Density audit: delivery can actuate, but cannot yet release

Rapier 0.20 reports collider default 1 kg/m³ and sphere mass
0.0000030536278 kilograms, hence **3.0536 mg**.
The earlier delivered-ball script omitted density; the previous at-rest
pocket experiment declared 1000 kg/m³ (3.0536 g). Length-unit parameter
0.1 m was unchanged across this paired comparison. The standalone
fixed-cup outlet did explicitly use density 1000 and was not part
of this mismatch.

In the same raised split-cup geometry, reseed the measured corner or the
prior preload at the same height above the floor as the earlier test.
Both poses at density 1000 cross once in all 12 tests. The fine-rate runs
never meet the original terminal angular-speed cutoff; one coarse
preload run does. At density 1, no case crosses. Corner initial weighted
lever magnitude is 100.41 mm (moment 3.008 mN·m at density 1000; same
sign toward center as preload at 3.029 mN·m). Ideal rigid-carriage work
to midpoint is 1.86 mJ vs 1.999 mJ respectively, not a claim of transfer
efficiency. At low density the same estimates are only 1.86 and 2.00 µJ,
versus a detent barrier of 380.5 µJ.

The causal paired test directly changes density at the actual arrival,
without recreating or resetting contact state. Explicit 1 reproduces
the original implicit-default output byte-for-byte. At 1000:

| Hz | Appropriate floor, real / sensor jaws | Exactly one flip, real / sensor | Real contact, final quarter | Real release below y=−150 mm |
| --: | --: | --: | --: | --: |
| 960 | 18/18 / 6/18 | 18/18 / 0/18 | 18/18 | 0/18 |
| 1920 | 18/18 / 6/18 | 18/18 / 0/18 | 18/18 | 0/18 |
| 3840 | 18/18 / 6/18 | 18/18 / 0/18 | 18/18 | 0/18 |

All active final angles are beyond opposite 0.6 rad, but none reaches
the final angular-speed cutoff 0.1 rad/s at 1 s; none demonstrated an
unloaded hold. A gate requiring no flip and centered retention is not a
gate for a completed actuation here. It remains formally failed. Delivery
to first flip is now demonstrated under the declared simulator assumptions.
Next design obligation is passive exit and unloaded hold, not a tighter
preload window. No statement on actual stock marble mass or mechanical toy.

From the UMC repository root run:
- `node path/to/test.mjs`, or set `BALL_DENSITY=1`.
- `node path/to/delivered-density.mjs`, or set `BALL_DENSITY=1000`.
- `BALL_DENSITY=1000 node path/to/delivered-observe.mjs`.
