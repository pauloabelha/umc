# M-18 receiver experiment

A pair of 21.6 mm marbles needs 1.08 cells of clear width to pass abreast.
The [previous tray](dynamics.mjs) narrows from half-width 0.58 to 0.52
and 0.38. In a repeated centered BC, BC, CB trial, both balls of CB
wedged at the lower end while the tray stayed at the 1.45 radian stop.
The [5194 inventory, page 2](../../../../../references/vtech/super-action-5194-build.pdf#page=2)
shows a broad, rounded scoop end. Its internal width is unknown.
Test keeping the two final widths broad. These are engineering estimates,
not measurements of a stock part. No new force or release latch is allowed.

## Development and selection

Units are 40 mm cells and SI seconds. Keep the archived 2 g B and 4 g C
marbles, use the common 21.6 mm diameter of Bit, friction 0.10, restitution
zero, 1/960 s and 12 iterations. Keep the existing boxed tray, 2.5 × 2 g
counterbalance at x = −0.70, release height 0.95, damping 0.20 and lip
height 0.25. Use the downstream sorter study's 1.00 wide receiver
dropping 0.15 across 3.95 cells. All uncertainty in the stock dimensions
and mass distribution remains. No parameter is changed during a run.

The development pilot compared half-widths 0.58, 0.60 and 0.62, fixed
counterweight heights −0.30, −0.35 and −0.40, and stop angles 1.35, 1.45
and 1.50 radians. The clear two-wall outlet at half-width 0.60 is 1.13
cells at the nominal profile and 1.13 at the last box, allowing two
balls and 0.05 cell clearance. The 0.58 lower end tests the narrowest
previous bowl width admitting both balls. A lower counterweight increases
empty restoring torque at the stop. Each run tries BC then CB at centered
release, then the same for opposite ±0.025 and ∓0.025 offsets. The pilot
found an all-pass block across the two lower counterweight heights.
Freeze width 0.60, height −0.35 and angle 1.45, retaining the original
balance and stop and the central width. Reproduce all 27 rows with
the stricter contact and outlet checks below. Also run the original narrow
outlet as a paired control with all other settings fixed.

## Independent test

Without tuning, each holdout world attempts twelve pairs. Cycle BC, BC, CB,
CB three times (and the complementary order starting at CB). Cross these
two starts with first offsets −0.040, −0.0125, 0.0125 and 0.040 and
three interarrival gaps 1.375, 1.625 and 2.000 seconds. The second offset
is the negative of the first. Test a separate 32-pair centered stream at
1.5 seconds, then two such centered trials with the receiver omitted.
Run BB and CC sequences independently, outside the mixed-pair contract.
Compare actual outcomes without assuming the physical tray rejects them.

The first ball must remain in the tray after the prescribed gap with
|angle| below 0.05 rad and |speed| below 0.15 rad/s. Require two forward
crossings at x = 4 over the receiver after contact with it, and a rearmed
tray at three seconds after the second release. Record world ticks,
positions, velocities, hinge pose and failure causes. Remove bodies only
after correct terminal crossings. Never move or reset the tray. Stop each
stream at the first failure, preserving all attempted rows. Any failure
must remain in the report. These tests concern the isolated barrel and
receiver. They say nothing about simultaneous admission into the sorter.

## A real merge3 → B → X passage

Fit the existing M-03 above the same M-18. Retain the same two spheres
until the M-56 outlet aperture observers remove them. The approach has a
left source from merge2 and a right source from S1.helper. Only B can
arrive from the right in this room, so test BC from left-left and right-left,
CB from left-left and left-right. Each pair must cross the actual M-03 neck,
M-18 receiver and correct sorter exits in that order. The material C must
reach X.control. B must reach X.helper. End at those two outlets.

Fit within the nominal tray length with the neck far enough above the
pivot for the rotating lip to clear. Exploratory placements that dropped
below the unloaded swept rim or launched across the tray were discarded
for collision and escape risk. Use a longitudinal approach, x shifts
−20, −12 and −4 mm and neck heights 64, 72 and 80 mm. First use the
pilot receiver width 1.00 and T-17 offset 0.20. Then compare the
independent shared experiment's width 0.90 and T-17 offset 0.40.
Both use drop 0.15 and gap 0.60. Freeze the latter and the center
placement after screening. Compare a retained stream of the four legal
arrivals repeated three times at nominal release, then ±0.5 mm and
±1 mm offset at 138 and 142 mm inlet distance. Do not vary the force
law. Test removal of each approach and the bowl. Report every truncated
stream and any surviving cut.
