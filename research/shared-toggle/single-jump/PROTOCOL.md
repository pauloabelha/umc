# Can the same pit send low and high drops to different tracks?

This screen follows exploratory sweeps of free flight and two pilots.
The fixture retains the standard simulated gate and uses three default
straight tracks in its local frame. The release is externally staged,
from rest at (90, 65, 90) for A and (90, 260, 90) for B, in mm. These
are center heights above the datum, with one vertical line for both.
Receivers run along x, centered at z = 90 mm.

| Receiver | Start x | End x | Floor y |
| --- | ---: | ---: | ---: |
| Common | 0 | −300 | −60 |
| Short | 300 | 600 | −360 |
| Long | 360 | 660 | −300 |

## Prospective rules after the pilots

* For every displacement in {−1, 0, +1}³ mm, apply the same displacement
  to both starts during one word. Run ABBA and BAAB separately from both
  initial bits at 960 and 1920 Hz. Each word gets its own fixture. Within
  a word re-stage the same marble every 1.5 s with the rocker left alone.
* The rocker must pass the existing bare-gate check on every drop. Its
  recorded initial orientation must match the expected next exit and have
  magnitude at least 0.35 radians. Require exactly one sign change, correct
  outgoing arm, retention through the end of the trial, and ≥ 250 ms
  between receiver exit and re-staging. Each drop must cross exactly one
  receiver output moving outwards, 4–25 mm above its floor and within
  19.5 mm of its centreline (strict bounds). Score against the expected
  sequence even after a failure.
* Every left branch must take Common. Every right branch must take Short
  after A, Long after B. Record the x coordinate on descent at 11 mm above
  the Long floor for right branches as a diagnostic. The delivered track
  is scored by its output, independently of the diagnostic.
* Control at zero displacement for both words, states and rates. Remove
  only Long. Predict Short for both right branches, Common for both left.
* Preserve all failures. This is a finite contact experiment on a model.
  No commercial connectors, two-source feed or closed return are tested.

## Exploratory follow-up with physically separate starts

After completing the above grid, replace A by a resting marble on the
existing inlet ramp at (90, 73, 5) mm. B is unchanged. First try the
revised centerline receivers and 1.5 s period (`ramp`). Then move Short
back one cell to x = 240 mm and extend the period to 2 s (`shift`).
These two exploratory runs use ABBA at dx = −1, 0 and +1 mm,
dy = dz = 0, both rates and both initial bits. Retain the same scoring
rules including the minimum 250 ms between delivery and the next release.
