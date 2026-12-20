# All three counter return lanes reach the common plane

One fixed 180 mm converging outer wall changes the high-right lane
from a shoulder ride to a centered discharge. It requires no state,
sensor, timing, or change to the aperture; the physical collar for
a real three-to-one merge remains unfinished.

The same ball in each run reached exactly the expected aperture with
correct held bit state: 8/8 guided (0, 1, 2, 3 at both 960/1920 Hz),
8/8 approach cuts reached none, and 6/8 matched unguided runs
reproduced the isolated high-right failure. For the high-right exit,
+19.000 mm lateral offset became +7.287/+9.999 mm on the same plane,
inside the unchanged 18 mm gate. Its outward velocities are
0.282/0.308 m/s, with 0.018/0.015 m/s inward transverse velocity.
The left/right offset and speed differences should remain in the
qualification of any common merge.

### Measured nominal receiving conditions

At world x = −5 cells, each lane is headed west. Numbers below are
physical adapter units, not discrete machine coordinates. Z and height
are chord-estimated COM at the plane; velocity is the second sample.

| Lane | World Z (mm) | Lateral offset (mm) | COM height (mm) | Exit speed (m/s) | Z velocity (m/s) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Low | 102.022–102.241 | +12.022–+12.241 | 10.882–10.970 | 1.164–1.184 | +0.00010–+0.00046 |
| High-left | 284.345–284.407 | +14.345–+14.407 | 10.927–10.929 | 0.541–0.558 | +0.00547–+0.00548 |
| High-right | 397.287–399.999 | +7.287–+9.999 | 10.928–10.930 | 0.283–0.308 | −0.01821–−0.01538 |

The common station has three outlets, not one. This evidence is for
nominal Rapier tests, not CAD manufacturability, tolerance, repeated
operation, a lift connection, or autonomous return. The long guide is
a fixed collision wall on the existing level track, not a new semantic
operation. The next admissible target is a merged outlet with three
positive branch-conditioned trials plus one cut for each branch,
keeping the existing approach and measuring velocity at lift capture.

```sh
cd research/shared-toggle/counter-guide
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
