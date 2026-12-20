# Dock requirements at the actual reader

The declared reader connection in `src/components/t-gate.js` is
input `[1.5,1,0]` lattice units, outward normal `[0,0,-1]`, up
`[0,1,0]`, lying on the boundary of a 3×2×3 cell footprint. The
cell is 60 mm, so the mating outlet at that world datum is
`[90,60,0] mm`, normal `[0,0,+1]`, up `[0,1,0]`. The separate
fixture in `src/simulator/lattice-experiment.js` starts the ball
13 mm above and 5 mm forward of that mating point: `[90,73,5] mm`.
Do not mate the chute at the staged COM, nor compare a lift's structural
port height directly to the ball-center elevation.

Across nine pinned staged cases, all 360 reader calls passed. The only
perturbations were dx = −1, 0, +1 mm and forward speed 0, 0.05,
0.10 m/s, with other inlet velocity components zero. This provides
neither arbitrary capture volume nor tolerance between the tested points.
At staged z the inside wall face planes span [59.206,120.794] mm,
leaving a radius-eroded center interval [70.496,109.504] mm for those
planes alone. That interval is **not** a pass interval. The ball center
tangent to the actual upper deck is y=70.654 mm there; the fixture
begins 2.346 mm above supported rolling height.

A hypothetical 200 mm *ball-center* rise from the measured blind
outlet leaves 21.217 mm head above staged COM or 23.563 mm above
the tangent center at the staged plane. Reserving 0.10 m/s forward
translation needs 0.510 mm, leaving at most 20.707 mm of staged-height
head for dissipation or other requirements. These are necessary
energy comparisons from a quiescent port, not geometry, loss, or arrival
proofs. Negative control: free fall to stage height would have 0.645
m/s downward velocity, outside the staged launch conditions despite
positive head. Require continuous support/capture, aligned ports,
actual entry pose and speed, then an independent same-marble
branch plus cut-return control. No loaded test was done.

```sh
set -o pipefail
sha256sum -c frozen.sha256
bash replay.sh /path/to/umc | cmp - receipt.json
```
