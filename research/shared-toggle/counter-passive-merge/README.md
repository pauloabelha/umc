# Failed first merge: a level plane was insufficient

The first four-piece collector (floor, low wall, converging wall,
straight wall) used a level floor and a nominal 60 mm throat. **2/8**
intact trials reached the strict common aperture, both low-branch
trials at 960 Hz. The legacy observer marked four other intact
runs as exited without an acceptable aperture chord; the right
branch in both rate settings did not reach the terminal by 12 s.
All eight matched approach cuts and eight matched floor cuts passed
the control requirements. The saved receipt retains all rows.
No component was adjusted after observing these numbers.

The next design is not exempt from the same 18 mm aperture: narrow
the physical throat to center the ball and slope the supporting
floor down one cell to give the low-speed approach some drive.
This reject says nothing about the existing separate-dock witness.

```sh
cd research/shared-toggle/counter-passive-merge
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
