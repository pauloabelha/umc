# One arm can remember the drop height

A marble approaching a pit can lose its lateral position and still
carry information in its speed. In this contact model the marble
leaves the rocker on the side the upright moves to. On the **left**,
one track catches both drops. On the **right**, fast marbles reach a
distant shelf. Slower marbles fall below its lip onto a lower track.
The receivers are three unmodified [straight tracks](../../../src/components/straight-track.js).
The [rocker](../../../src/components/t-gate-mechanism.js) is unchanged.
There is no active diverter, ski jump or velocity sensor.

| Next exit before drop | Feed A, low | Feed B, high | Next exit afterward |
| --- | --- | --- | --- |
| Left (0) | Common | Common | Right (1) |
| Right (1) | Short | Long | Left (0) |

In the main experiment both drops start from rest on the same vertical
line. Their center heights are 65 and 260 mm above the gate datum.
For each word we keep the hinge running, re-stage the same marble
externally at each start and measure actual receiver exits. The [protocol](PROTOCOL.md) gives the
coordinates, perturbations and checks.

## Why the shelf matters

Exploratory bare-gate sweeps showed that higher releases can increase
range, but some also disrupt switching. We chose the two heights before
testing the receivers. A first arrangement placed the Short and Long
floors at −300 and −240 mm, starting at x = 240 and 360 mm. It passed
47 of 48 drops. At 1920 Hz with the initial exit left and x shifted
+1 mm, the second drop of ABBA flipped correctly yet reached neither
receiver. Its center was at x = 351.74 mm when it reached one radius
above the Long floor.

Moving both right tracks down 60 mm gave the faster marble more time
to reach Long. We also shifted the start of Short to x = 300 mm. This
version passed the 48 pilot conditions. The larger screen includes these
same conditions, so they are counted once.

In the [larger screen](summary.json), all 864 drops flipped once, held
the new position and reached exactly the intended receiver. Both left
branches shared a track in 432 cases. On the right, the lower feed gave
216 short flights and the higher feed gave 216 long ones. When the marble
center was one radius above the Long floor, x ranged from 296.59 to
325.64 mm for A and from 376.05 to 497.08 mm for B. Long begins at
360 mm. These are observed ranges on a finite grid. Removing Long sent
both right branches to Short and preserved the left branch, matching
all 32 predictions.

## Two different starting positions

Could the ordinary ramp supply the slow feed? We tested the same gate
with A released on its ramp and B dropped from above. The first trial
passed 24/48. All high drops succeeded. On A, the left deliveries were
too late for the specified settling window and the right ones missed
the accepted output. We moved Short 60 mm toward the gate and increased
the staging period from 1.5 to 2 seconds. All 48 drops then passed.
This pilot varies only x by ±1 mm and uses one four-letter word. The
864-drop result above concerns the two vertical releases.

The [runner](run.mjs) exports the revised ramp fixture as
`await jump(initial, hz)`. Here `initial` names the next exit. Its
`drop('A')` and `drop('B')` return the measured gate motion and receiver
crossings, and `dispose()` frees the physics world.

## Limits

A shared line of fall isolates speed in the first experiment. The ramp
pilot offers two distinct starts. Neither experiment delivers the
marble to those starts under its own motion. Each wire would have to
restore the required entry conditions even when its input speed varies.
The outputs are measured at track ends. There are no downstream wires,
supports, lifts or transfers between gates in the experiment. The
simulator's dimensions and losses are estimates. Real connector fit and
the behavior of the commercial lever remain open.

## Replay

Use Node 24.24.0 and Python 3 after `npm ci` at the repository root.
From this directory run

```sh
set -eo pipefail
sha256sum -c sources.sha256
bash replay.sh | python3 audit.py | cmp summary.json -
```

The [runner](run.mjs) uses [the same fixture](../transverse/model.mjs)
at 960 and 1920 Hz. The [audit](audit.py) checks every planned case once
and recomputes receipt and retention from the measurements. Both time
steps use the same engine. Repeated simulated drops are dependent and
give no statistical reliability guarantee.
