# Slotted pocket, passive release, unloaded state

Split the floor and **both walls** into two axial rails. A 12 mm central gap
lets two fixed 4 mm-diameter spherical fingers reach the marble without
touching the rocker. The z intervals are disjoint: the rails start at
|z| = 6 mm, the finger reaches |z| = 3.5 mm; hence at least 2.5 mm nominal
clearance independently of angular pose for pure rotation about z. The
empty sweep additionally conservatively bounds clearance ≥2.485 mm from
4,097 poses plus a worst-case between-sample displacement. No coupled
trial registered an arm/finger solver contact. There is no event-triggered
actuation. Rapier length unit is 0.1 m, fixed for active/sensor controls.

The marble starts at rest inside the raised pocket. After crossing center
it encounters the stationary finger, is deflected out in z, and ceases
contact with the rocker. Pass: exactly one center crossing, finger contact
strictly after crossing, later ball clearance beyond |z| = 30 mm,
last rocker contact before 1.8s, final angle opposite with magnitude >0.6
rad and final angular speed <0.1 rad/s by 2s. Same initial signs and three
offsets. Both mirrored signs are exercised. Controls make fingers
non-colliding; they still retain marble contact through 2s.

| Hz | Full release + unloaded settlement | Finger sensors |
|---|---:|---:|
| 960 | 6/6 | 0/6 |
| 1920 | 4/6 | 0/6 |
| 3840 | 6/6 | 0/6 |

All active arms crossed once and settled, but two opposite-signed offset
cases at 1920 Hz retained the ball, so the component is not qualified.
All active cases reached finger contact 118.75–120.84 ms after center.
Sensor controls flip but do not release. This is a bounded witness of
mechanical actuation followed by unloaded retention in simulation; no
sequential reentry, fixed-input routing, receiving track, or manufacture.

`node clearance.mjs` reproduces the sweep receipt.
`UMC_REPO=/path/to/umc node spheres.mjs` reproduces all 36 receipts.
The prior candidate with slotted floor only and solid walls is archived as
`solid-walls.mjs` with default length unit and 0.1 m trials; all enabled
cases had an unwanted solver contact, despite an ideal purely angular
sampled clearance bound of ~0.39 mm. Do not conflate a pose-only certificate
with actual solver handoffs or joint motion; the final candidate qualifies
both at its stated model settings.

## Why two balls stayed captive at 1920 Hz

`diagnose.mjs` repeats the six enabled 1920 Hz cases without changing
geometry, logging every sample during the first 0.50 s of finger contact.
The four successes move farther than 55 mm in z within that window,
briefly lose rocker contact, and reach 0.146–0.156 m/s peak positive z
velocity. The two retained cases never lose rocker contact and maintain
finger contact at every sample in the window. They move at most 1.59 mm
sideways, even though their transient peak z velocities reach about
0.080 m/s. This is a local trapping observation, not proof of a particular
friction mechanism. The next extractor should guarantee sideward
displacement through geometry, not rely on a nearly centered round
interceptor impulse. Invariant inlet geometry remains a separate problem:
the direct selector's low-side deflection is opposite the raised pocket
that can apply sustained torque. A fixed crossover or phased linkage
would have to invert that transfer, without resetting the rocker.

`UMC_REPO=/path/to/umc node diagnose.mjs | gzip -n > diagnosis.json.gz`

The complete fine-step instrumented trace can be regenerated with
`UMC_REPO=/path/to/umc node diagnose.mjs > diagnosis.json`; the archive
check is recorded in `diagnosis.sha256`. The complete per-trial results
remain versioned in `runs.json`.
