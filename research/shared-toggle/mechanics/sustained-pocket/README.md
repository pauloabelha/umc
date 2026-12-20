# Sustained-work fork: captive rocker pocket

Two visible U-pockets at ±60 mm share one oscillator/latch body. A 9 mm
radius ball of density 1000 kg/m³ (3.05 g) starts at rest inside the raised
pocket. Gravity on the ball and collision with the moving pocket carry the
arm over its center. The passive double-well and joint stops are retained.
This physical subassembly selects the initial pocket offline; it is not
a complete entrance, release, coupled selector, or two-port cell.

Compare removal of bottom contact (the same colliders become sensors;
side walls remain, geometry and nominal inertia otherwise unchanged).
The fixed grid includes both initial angles ±π/4, ±2 and 0 mm initial
offset, each of 960/1920/3840 Hz. Integration lasts 2s. A pass is exactly
one zero crossing and final angle beyond 0.6 rad on the opposite side,
with terminal absolute angular velocity <0.1 rad/s.

| Hz | Real pocket | Non-colliding bottom |
|---|---:|---:|
| 960 | 6/6 | 0/6 |
| 1920 | 6/6 | 0/6 |
| 3840 | 6/6 | 0/6 |

All passing marbles drop 42.94–45.66 mm by first crossing, releasing about
1.29–1.37 mJ of gravitational potential. The detent barrier is 380.5 µJ,
about 12.7 mm ideal drop. The difference is not lost energy alone: terminal
kinetic energy, geometry, friction, damping and contact all contribute.
The arm settles at its opposite 0.83-rad joint stop, but the marble stays
in contact and is not released. The dwell cannot count as a completed
transition; load-assisted retention is not unloaded memory. The next
mechanical test is a passive interceptor or release window positioned
after center but before the arm comes to rest. Require both marble exit
and the unloaded latch remaining in its destination well.

Reproduce `UMC_REPO=/path/to/umc node pocket.mjs > rerun.json`.
The 36-case receipt reproduces byte-for-byte.
