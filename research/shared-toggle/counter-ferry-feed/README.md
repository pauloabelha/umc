# One powered lift tier after the three-way collector

Mount the existing eight-pocket FerryElevator westward directly
against the graded collector outlet. Its own existing lower feed
geometry accepts the substantial speed and spin spread measured at
the collector exit; there is no added trigger, waiting gate, runtime
repositioning or second ball. The motor starts at experiment time zero,
not when the ball enters.

**8/8** original two-bit starts reached the intended branch, the
collector/ferry boundary, then the ferry's named crest aperture at
960/1920 Hz. The same body gained 60.059–60.099 mm in COM height
between the two accepted directed aperture brackets. The observed
hinge values at both apertures match the open increment and hold
for an additional 250 ms. In **8/8** matched fixed-rotor controls
the collector boundary is reached, but the crest is not.

Outlet marks needed for the next fixture: world port datum
in the physical fixture is (−1.44 m, 0, .09 m), facing
west. The COM at crossing was 11.114–11.124 mm above the datum and
+15.306 to +15.319 mm off-center in world Z. Sampled velocity
`vx=-.3395…-.3384`, `vy=-.0618…-.0616`,
`vz=-.1719…-.1706` m/s. That sideways velocity matters for a
seam; matching port anchors by themselves will not center it. Sampled
angular velocity is recorded in the receipt; total inlet-to-outlet
time is 3.255–3.875 s. These are eight natural arrivals at a single
motor start phase, not a controlled phase or tolerance sweep.

Low-gate inlet datum lies at +2 cells in y, while the collector starts
this lift at −1 cell, so a return needs a total geometric rise of
three one-cell tiers (180 mm in this fixture, 8.829 mJ of
gravitational energy for the 5 g ball) before losses. After the first
tier, at least two more ideal one-cell rises remain, with zero
geometric head allowance for intervening drops. The outlet also points
away from the gate. Before mounting a second ferry, audit the swept
geometry, support and seams and qualify a real connector with these
arrival vectors. The completed target is still eight successive
increments on the same body with an independent cut. This witness is
a first powered stage, not a completed return, a lattice-mounted kit
component certification, or a hardware result.

```sh
cd research/shared-toggle/counter-ferry-feed
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
