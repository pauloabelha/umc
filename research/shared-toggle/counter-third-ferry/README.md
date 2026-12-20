# Third lift static gate and return-budget appendix

The third ferry and bridge repeat the widened second-stage local
placement, translated by (−201.000, +59.620, −3.736) mm. Earlier
bodies and drives stay fixed. The adjacent fixed-body SAT minimum is
0.049354 mm; the plate has 13.720/7.082 mm of exact all-phase rotor
separation. Complete neighboring ferry envelopes separate
longitudinally by 9.255 mm. The new stage and plate also have
179.736 mm longitudinal margin to earlier nonadjacent bodies.
Measured second-crest velocity projects the ball center to within the
new widened plate with a full-radius lateral allowance. This
qualifies a nominal geometric screen, not a manufacturing fit or
proof of plate contact.

## Integrated outcome

**8/8** intact runs reached all seven directed apertures on the same
original ball and preserved the expected open-register word. The
word remained correct 250 ms after third crest. All four presets,
including wrap, passed at 960 and 1920 Hz with unmodified release
and continuously running stock simulator drives. Third crest was
observed at 13.204–18.203 s after launch. All **8/8** matched
third-plate-only cuts reached the second crest but passed neither
third aperture within 30 simulated seconds. Both third-tier
rotor and upstream support remain present in the cut.

Against the original two-tier receipt, all 16 selected-lane and
collector checkpoints are byte-identical. The original first and
second crest observations are not all bitwise identical when an
assembly is added: 7/16 first-crest, 7/16 second-inlet, and 4/16
second-crest records match exactly. Greatest observed time shifts
are 3.125, 4.688 and 5.208 ms, respectively, and greatest COM
height/lateral changes are 0.0123, 0.3364 and 0.0131 mm.
All satisfy the predeclared 8ms / 0.5mm prefix gate; there is
no claim of exact upstream trajectory over these three ports.

Third crest is at +11.113–11.123 mm COM height relative to its
own datum and +15.298–15.317 mm lateral offset. Velocity at its
later bracket is X −0.3394 to −0.3380, Y −0.0618 to −0.0615,
and Z −0.1717 to −0.1702 m/s. The outlet is still moving
sideways enough to require a serious next interface. No
tolerance/phase sweep, replay around the loop, or hardware was
demonstrated by this bounded fixture.

## Illustrative return budget, not a qualified path

The unchanged low-gate reader inlet datum is y = +0.120 m. The
third crest datum y = +0.119241 m is already 0.759 mm below it,
before any drop needed for steering or stable handoff. Never
interpret an isolated ball apex or COM crossing above 0.120 m as
evidence that its next support geometry lies above the inlet.

Repeating this passive seam plus ferry a fourth time
would place the port at (−2.0430, +0.178861, +0.078793) m.
The horizontal straight-line distance to the inlet is 2.134 m,
but the machine starts pointed west and must approach the reader
northward. One indicative W→S→E→N route with three 0.12 m nominal
radius quarter-turns is 2.860 m and allows only 58.861 mm head
(2.06% gross average grade or 2.887 mJ at 5 g) before seam and
capture margins. This sketch does not avoid actual collisions,
snap to the lattice, or qualify momentum/arrival speed. A
hypothetical single four-cell (0.240 m) powered lift at the collector's
−0.060 m datum gives 60 mm head and could point toward the reader
after a shorter horizontal run. It still needs a tested pickup,
discharge and passive angle/speed control. Neither option was
physically run or assumed in the proof.

```sh
cd research/shared-toggle/counter-third-ferry
set -o pipefail
sha256sum -c frozen.sha256
sha256sum -c budget.sha256
node preflight.mjs | cmp - clearance.json
node budget.mjs | cmp - budget.json
node replay.mjs ../../.. | cmp - receipt.json
```
