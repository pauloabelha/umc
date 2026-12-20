# Can selector impact scramble the old state?

A second Rapier 0.20.0 subassembly replaces the fixed vane with a dynamic
body on a revolute joint. Its mirrored starting poses are ±45°. A passive
double-well torque `−.004 θ(θ² − (π/4)²)`, angular damping 6, and joint limits
±.82 radians define this screening model. No force or torque depends on the
marble state. In the negative control, the selector collider is made a sensor
so it cannot impart an impulse (the downstream divider is unchanged).

Use the same 72 tests as the fixed-vane experiment. Success requires
physical selector contact, correct complete branch clearance without
splitter contact, and no crossing of the latch midpoint before capture.

| Integration | Movable vane success | Vane sensor valid exit | Vane sensor splitter impact |
|---|---:|---:|---:|
| 960 Hz | 18/18 | 0/18 | 18/18 |
| 1920 Hz | 18/18 | 0/18 | 18/18 |

Lowest angle on the original side before capture: .7847955 rad at 960 Hz
and .7847999 rad at 1920 Hz; initialized at .7853982. Thus the observed
motion toward the other state was small but nonzero. The result is for the
chosen inertia/contact geometry and does not identify a manufacturable
detent or tolerances. No actuating cam is installed: this result isolates
selector impact and proves no timing relative to a cam. In the next model
add a cam to the same moving body, retain the divider, and measure that
full clearance occurs before first cam contact and that the bit settles
after exactly one reversal. Do not conflate those checks.

Reproduce: `UMC_REPO=/path/to/umc node moving.mjs > rerun.json`; compare
with the archived runs.json.
