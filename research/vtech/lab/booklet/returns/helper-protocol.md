# H.return candidate

Isolate the H=0 return from the shared room. Admit one normal B to the M-08
funnel. Require crossings of H.right, all 13 driven outlets westward in order,
and the merge1, merge2 and merge3 necks downward. The M-18 tray must retain
the marble and the rocker must settle to 1. Observe up to 93,000 fixed steps
at 960 Hz, including 1,920 steps after merge3 for the tray to settle. Positions
and dimensions are SI. Contacts alone move the marble. The rotors use the
Loop motor law and one constant starting phase.

The first stack uses dx=130 mm and dy=135 mm with no offsets. The 13 wheel
pitches of 60 mm cover a 736 mm rise with room to descend. A 300 mm straight
clears the H.data ingress. Orient the first 90° bend west to avoid C's
northbound lift bank. The final turn feeds the narrower merge inlet with
the outer walls aligned. At fixed endpoints the first and subsequent bend
radii jointly set the final straight length. Scan 80, 90, 100 mm × 85, 90,
95 mm, leaving a positive approach length and more than the track half width
for the inner radius. Use the central 90 × 90 mm geometry, chosen before the
grid. Independently test ±1.2 mm lateral offsets and four rotor phases
between the one-second pocket intervals.

For a separate clearance test at the combined installation, position the
upper stack 140 mm per stage above merge3, shift merge1 by −25 mm along x
and lower it 30 mm. Test the frozen bends with nominal and ±1.2 mm entries.
These trials isolate the return. The complete room adds other marbles,
incoming speed, other tracks and hardware clearance obligations.

Remove each part individually, retaining the remaining colliders. The 9 grid
points, 4 perturbations and 3 clearance trials passed. All 32 removals
prevented completion. Missing seams stranded the marble at the preceding
wheel through the time limit. The remaining removals led to escapes. Real
radii, wheel pitch, traction, masses, bearing losses and mounting datums
still need measurement. The bevels are provisional.

Run from this directory.

```sh
node helper-test.mjs semantic
node helper-test.mjs nominal
node helper-test.mjs | cmp - helper-receipt.jsonl
```

For parallel jobs pass one argument per job and concatenate stdout in order
`grid`, `validation`, `cuts`, `wheels`, `seams`, `mounting`, `rails`.
The semantic run tests both materials and all 33 wires including the boundary.
The physical receipt records the tick of the H exit, each driven outlet,
each merge and final observation t. The ready field reports the tray and
rocker angle and angular-speed checks. Complete passage also requires the
held marble, correct pose and ordered crossings. q is the final position.
