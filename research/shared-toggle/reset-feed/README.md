# A marble can erase the bit by landing off center

The upright leans right when the next ordinary exit is left. We call
that state 0. To restore it, drop a marble on the **right paddle**.
If the paddle is raised, the marble tips it down. If it is already down,
the marble simply rolls away. In either case the marble leaves to the
right and the next ordinary marble goes left.

The reset marble must also have its own way out. The ordinary marble
arrives on a ramp and crosses the gate near the back. The reset marble
lands closer to the front. Two straight tracks at different levels
separate them on the right. Only one track is needed on the left.

| Feed | Bit before | Track reached | Bit after | Vertical reset | Horizontal reset |
| --- | --- | --- | --- | --- | --- |
| Ordinary S | 0 | Upper left | 1 | 90/90 | 36/36 |
| Ordinary S | 1 | Upper right | 0 | 54/54 | 36/36 |
| Reset R | 0 | Lower right | 0 | 108/108 | 54/54 |
| Reset R | 1 | Lower right | 0 | 36/36 | 18/18 |

This is the reset case of [`OneArm.fall`](../universality/OneArm.lean).
S and R correspond to feeds `a` and `b`. The simulations test a single
lever. They do not establish that commercial parts realize this table.

## Two ways to land on the paddle

The [gate](../../../src/components/t-gate-mechanism.js) and
[straight tracks](../../../src/components/straight-track.js) have their
published simulator geometry. In millimetres the upper tracks start at
(0, −60, 120) and (180, −60, 120) and run outward. The lower right track
starts at (180, −120, 60). All are 300 mm long. The ordinary feed starts
at (90, 73, 5) on the gate ramp.

1. [Vertical release](PROTOCOL.md). Drop R at (115, 80, 81.5), from rest,
   25 mm right of the axis. Test RRSS and SRRS at every pair of horizontal
   offsets in {−1, 0, 1} mm. [All 288 calls passed](summary.json).
   Removing the lower track lost all eight R deliveries while preserving
   the eight S deliveries and the state updates. Moving R back over
   the axis from bit 0 changed the exit to left and left bit 1 in both
   controls. This isolates the role of the offset.
2. [Horizontal approach](ROLLING.md). Add a fourth straight track at
   (−240, 120, 81.5). Launch R along it with prescribed initial speed
   0.45, 0.475 or 0.50 m/s and zero spin. It travels 280 mm to the lip
   and falls freely. At y = 80 mm the center crossed x = 106.36–113.20 mm.
   Test RRSS at transverse launch offsets of −1, 0 and 1 mm.
   [All 144 calls passed](rolling.json). A [preliminary bare-gate probe](probes.csv)
   from bit 0 at 0.40 m/s gave the desired side but three flips and
   the wrong stored bit. Scoring only the exit would miss that failure.

Each word uses one marble, externally placed again every three seconds,
with the hinge untouched. Both initial states and rates of 960 and 1920 Hz
were tested. The counts describe a deterministic grid, with shared histories
within each word. Both fixtures use the [low-loss defaults](../../../src/materials.js)
for marble and straight tracks. The gate keeps its own contact settings.
No rolling without slip is assumed.

**The next challenge is delivery between gates.** The lower track carried
the ball against a wall, about 19 mm off center and only 0.5 mm inside
the scoring aperture. In the horizontal experiment the reset marble left
that track at 0.61–0.79 m/s, outside the tested launch speeds. Neither
the speed nor the position can be assumed suitable for another reset.
The supports, half-pitch track placements, feeds and physical clearances
remain unverified on stock hardware.

## Replay

Use Node 24.24.0, Rapier 0.20.0 and Python 3.9 or later. After `npm ci`
at the repository root, run `bash replay.sh` here. This reruns the probes
and both grids, checks source hashes and compares the rescored summaries,
including SHA-256 digests of both complete raw traces. To inspect the
individual calls, use `bash measure.sh` or `bash measure.sh rolling.mjs`.
The inherited `run.pass` field measures ordinary alternation only.
[`audit.py`](audit.py) checks the required transition for each feed
from the measured angles, sign changes, crossings and times.
