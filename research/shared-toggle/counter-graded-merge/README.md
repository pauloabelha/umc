# Three physical returns now reach one named aperture

A one-cell downhill floor and four fixed guide walls replace the failed
level funnel. Keep the three upstream branches and named entry ports.
Across all four preset bit values at 960 and 1920 Hz, the same ball
entered the intended lane and then crossed the **same collector outlet**:
8/8, including both 11 → 00 wrap branches. The independent directed
chord check, unchanged at ±18 mm, observed the expected hinge state at
both apertures and the value remained correct after 250 ms. Removing
each live approach denied any collector entry or exit in all 8 controls;
removing only the collector floor left all 8 intended inlet crossings
but denied all 8 outlet crossings.

The collector expands a roughly fourfold range of entry speeds into a
still important terminal speed range. Numbers below are physical
simulation values (scale 1); westbound speed is the positive magnitude
of X velocity. Spin Z is signed; the receipt includes vector spin and
all time brackets. The high-right branch enters spinning in the
opposite sense about Z but leaves rolling with positive Z spin.

| Lane | Entry X speed (m/s) | Entry spin Z (rad/s) | Outlet X speed (m/s) | Outlet Z offset (mm) | Outlet spin Z (rad/s) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Low | 1.068–1.156 | +49.45–+50.58 | 1.135–1.282 | −13.001–+11.700 | +103.68–+117.27 |
| High-left | 0.529–0.547 | +47.86–+49.98 | 0.898–0.905 | −13.004–−13.001 | +82.09–+82.77 |
| High-right | 0.273–0.299 | −44.58–−40.53 | 0.813–0.814 | −13.003–−13.001 | +74.30–+74.39 |

**Geometric and energy cost.** The nominal run from x = −5 to −21
cells spans 16 cells, including a 12-cell narrowing run and four-cell
straight outfeed; the port drops one cell. Physical box AABB at scale 1
is x [−1.260100, −0.299126], y [−0.068, +0.060], z
[+0.055999, +0.424] metres. Its integer-cell AABB is
`[-22,-4) × [-2,1) × [0,8)` (18 × 3 × 8 cells);
this is a conservative reserved envelope, not a validated snapped
module or count of occupied cells. It excludes all upstream pieces
and the future lift. At the current 5 g / 60 mm fixture dimensions,
dropping the ball one cell changes its gravitational energy by
2.943 mJ; a return to the former height must restore that additional
potential, before losses. The main compactness drawback is an
almost metre-long funnel just to accept three widely spaced exits at
very different approach speeds. The measured westbound outflow and
remaining lateral offset also still need a physically verified
capture interface; this is not a lift, a closed loop, or hardware.

```sh
cd research/shared-toggle/counter-graded-merge
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
