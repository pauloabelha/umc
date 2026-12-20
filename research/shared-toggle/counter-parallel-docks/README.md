# Parallel return lanes: high-left qualifies; high-right fails aperture

All three passive lanes share one world and discharge plane, but do
not yet merge. High-left now travels directly to the -5-cell plane
and passes at both timesteps: lateral displacement 14.34–14.41 mm,
speed 0.541–0.558 m/s. Low completion continues to pass all four runs
and all eight cuts miss every downstream aperture.

At both timesteps, high-right completes its U-turn, holds both bits
at 00 and physically travels through the discharge plane at
0.285–0.310 m/s. The legacy observer's 22 mm window says "exited".
But the ball is pinned against the outer wall at about +19.000 mm
from the intended dock center, outside the frozen 18 mm aperture.
It fails; the good decoded output and the legacy observer cannot
stand in for a real handoff. Overall 6/8 loaded and 8/8 cut runs
meet protocol. Next test fixed mechanical recentering or a designed,
independently qualified larger receiving mouth, never an observer
threshold change relabeled as the same test.

```sh
cd research/shared-toggle/counter-parallel-docks
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
