# Can a single rocker remember two things?

A rocker tells the marble to go left or right. Must the marble now
forget which way it came in? In the [public T-gate model](../../../src/components/t-gate-mechanism.js)
the answer depends on what we measure. The side tells us the old bit.
The position **across** the side can still tell us the approach.

![End view of the staggered tracks and two measured paths](transverse.svg)

This is a possible route to universality with ordinary marble-run parts.
We have a [Lean theorem](../universality/Bands.lean) about the routing
principle, a CPU experiment using the existing T-gate and four ordinary
model tracks, and a separate experiment with a custom collector. **Whether
the commercial parts realize the routing principle remains open.** The
[manual comparison](../STOCK.md) explains which assumptions need checking.

## Follow the same gate twice

Let S enter along the original ramp. Let T drop from above. Both meet
the same moving divider. When the rocker starts at zero the S marble
goes left and the rocker moves to one. Reintroduce the ball on T. It now
goes right and restores zero. Swap the order and the S marble goes right.
The job of the receiver is to preserve the S branch while giving both
T passages a common continuation.

| Old bit | Approach | Rocker arm | Straight-track receiver | Custom receiver | New bit |
| --- | --- | --- | --- | --- | --- |
| 0 | S | Left | Upper left | Left | 1 |
| 0 | T | Left | Lower left | Through | 1 |
| 1 | S | Right | Upper right | Right | 0 |
| 1 | T | Right | Lower right | Through | 0 |

The upper tracks keep the two branch answers separate. The two lower
tracks still end on opposite sides. Only the custom tray physically joins
them in these simulations. In the [correspondence test](../../../tests/transverse.test.js)
the two lower labels are *decoded* as one through label. The physical
distinction is visible in every archived exit.

## What changed and what failed

Each row links to its prospective rule. A call is a single staged
passage. Rates are 960 and 1920 Hz, with both starting bits. Later
screens keep all earlier failures.

| Screen | Observation | Consequence |
| --- | --- | --- |
| [1. Bare gate](PROTOCOL.md) | Both high drops often reached the same lane. The ramp and lower drop passed 6/8 whole-ball clearance tests. | A center can be on the expected side while part of the ball crosses the dividing plane. |
| [2. Shelves with inner lips](RECEIVER.md) | S passed 128/128. All 128 T calls failed to exit. | A 21 mm pinch at the seam stopped a 22 mm marble. Later staged calls after a jam give no evidence of recovery. |
| [3. Remove the inner lips](OPEN.md) | All 256 intact calls passed, including every four-letter word. Removing the tray floor gave the predicted 16/16 control outcomes. Removing both shelves gave 8/16. | The cut required S to miss every outlet. Instead, all eight S calls reached the through outlet. The original control failed. |
| [4. Offset both starts](OFFSET.md) | Intact 240/288. All 48 failures were T calls at −1 mm in z. The new prediction that removing the shelves sends both approaches through passed 288/288. | Moving T toward the front cheek erased the distinction. |
| [5. Four straight tracks](TRACKS.md) | Nominal 32/32. Lower-track cuts 16/16. Noncentral offsets 103/128. | Of 25 failed T calls, 24 took an upper track and one missed the accepted outlets. |
| [6. Center the T feed](CENTER.md) | Four tracks 288/288, custom collector 288/288. All 16 cut outcomes passed in each fixture. | Both designs passed this discrete grid with the revised feed. |

The front cheek ends at z = 67 mm. A zero-speed vertical drop needs
its center at least one radius farther in to clear that edge. The upper
track's nearest wall begins at z = 85 mm. Halfway between 78 and 85 is
**81.5 mm**. Screen 6 changed the nominal T center from 78.5 to 81.5 mm.
It repeated STTS and TSST at every combination of −1, 0 and +1 mm in x
and z. Each input occurred with each bit. These runs use two
time steps of the same Rapier engine. Repeated deterministic calls share
histories and do not give an independent estimate of reliability.

Across both centered fixtures, T centers crossed the gate mouth at
80.028–83.062 mm and S centers at 102.001–102.008 mm, rounded. The
center threshold at 90 mm classified all 576 calls. The actual deliveries
were measured separately. In particular, a near ball can touch the edge
of the upper track. The lower-track ball ran along a wall, at an offset
of about 19 mm from the track center, only 0.5 mm inside the scoring
aperture. This is a narrow result.

## What Lean proves

A divider only sees the side and the landing point. In
[Lanes.lean](../universality/Lanes.lean) a rocker passage, a passive
classification and a fixed wire are three separate moves. Only the
first can change storage. `Lanes.boundary` identifies every return to
a port with exactly one ideal step per three moves, in both directions.
The interpreter keeps its fixed wiring and the same input inscription.
`Lanes.finite_universal` handles finite boards. `Lanes.direct` transfers
the direct compiler too.

What if each landing differs from the last? Let N be the greatest
permitted near coordinate and F the least permitted far coordinate on
one arm. A fixed threshold e can send all coordinates below it through
and all others to the branch precisely when N < F. Necessity follows
by testing the two extremes. For sufficiency take e = F. Apply the same
argument on the other arm. [`Lanes.Bands.gap`](../universality/Bands.lean)
proves this criterion for integer coordinates. `Lanes.Bands.project`
proves prefix agreement even between moves. `Lanes.Bands.universal`
chooses the divider before the program, tape and disturbance sequence.
It proves raw halting equivalence, the decoded result and divergence.

The original [exchange obstruction](../lean/Abelian.lean) still applies
when the path forgets the approach. The missing resource in that model
is a distinction that survives a visit to the same stateful element.
Here it exists only during flight, as a position. An observer checking
the threshold never applies a force or chooses an exit.

## Scope and reproduction

No manufactured mechanism was tested. The T input is an externally
staged gravity drop. In every multi-call word, the runner replaces the
same body at its next starting pose after three seconds and clears its
velocity and spin. The hinge persists. No track carries the marble back.
Every collision uses the existing CPU backend, with its estimated
dimensions and low-loss materials. The four straight tracks are stock
*simulator* components in a staggered arrangement. The two half-pitch
offsets, supporting structure, real feed and downstream joins have
no commercial fit certificate.

From this directory, after `npm ci` at the repository root, run

```sh
set -eo pipefail
sha256sum -c sources.sha256
python3 audit.py | cmp summary.json -
node --test ../../../tests/transverse.test.js
bash replay.sh
```

The [audit](audit.py) checks coverage, re-evaluates the gates against
coordinates and retained signs, and reproduces the [summary](summary.json).
The full replay compares the records byte for byte. Use Node 24.24.0,
Rapier 0.20.0 and Python 3. Set `JOBS=1` for serial execution. The original
[protocol and driver hashes](first-run-hashes.txt) record the versions
used when each screen was introduced. The current sources consolidate
the parallel runners and receiver selection. Records are grouped by
rate and starting bit. The first attempt to collect screen 6 was
interrupted by a launcher edit, so the full matrix was rerun.

For the next physical test, check whether the green lever accepts two
approaches. Record the initial lean and the crossing coordinate, then
check a stock connector at each output. A narrow or enclosed mouth may
erase the approach. A single reproducible overlap rules out that particular
threshold and feed geometry, even if the gate alternates perfectly.
