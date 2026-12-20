# Raised fixed transfer chutes into moving pockets: candidate rejected

A passive mirrored ramp runs from about |x|=33 to 103 mm, y≈163 to 127
mm. A vertical throat between |x|≈92–133 mm extends to y=112 mm.
Moving cups remain on the revolute shaft at local x=±60 mm, y=−100 mm
with split wall/floor geometry. Total width of this modeled pair is
about 269 mm, feed height 174 mm, relative to 18 mm-diameter marble.
The highest pocket wall under nominal ±.82 rad is below y≈102 mm.
This is an isolated **transfer**: a ball starts on the chosen raised
approach at x=±51 mm, not a common inlet; no connected selector is
substituted by software. A separate higher head would have to supply
the matched incoming pose physically.

Before loading, empty motor screens at low drive did not cover the
angular range (archived). A test-only fixed torque drives the dynamic
shaft through both ends. At Rapier default length unit, the solver
reported positive-distance contacts ~18.6–19.0 mm at the first record.
At the prior toy-scale setting (length unit 0.1 m), all six stop-to-stop
sweeps across 960/1920/3840 Hz in both directions had zero solver contacts.
No contact masks were changed. The loaded shaft uses only passive detent
torque and gravity-induced contact, no test motor.

| Hz | Active first moving-floor contact | Active sustained catch | Sensor first floor contact |
|---|---:|---:|---:|
| 960 | 6/18 | 0/18 | 12/18 |
| 1920 | 6/18 | 0/18 | 12/18 |
| 3840 | 6/18 | 0/18 | 12/18 |

Full success requires guide contact and sustained correctly sided
catch with no midpoint crossing in the first second. The active guide
only supplies short transits touching the rim region at highest launch
speed; the sensor control sometimes catches directly at low speed,
so the active geometry redirects usable trajectories away from the cup.
The preliminary contact-time proxy sums over both split rails and can
exceed elapsed time; this does not affect the negative active result
since even the upper bound remains below the 0.25 s catch gate.

No claim of an integrated gate. Preserve this failed transfer rather than
rescaling the same paths. A separate transfer stage needs a qualified
capture-and-drop funnel that sheds horizontal speed and terminates above
the entire swept envelope, then test trajectories against both rail
support and actual cup retention.

    UMC_REPO=/path/to/umc EMPTY=1 node transfer.mjs > empty.json
    UMC_REPO=/path/to/umc node transfer.mjs > runs.json

ROCKER_LENGTH_UNIT=1 reproduces the default-scale counterexample.
