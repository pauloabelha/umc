# Two orthogonal readers on one rigid shaft

A physically shared Rapier rigid body carries the two vane colliders at
z = ±65 mm and a cylindrical connecting rod between them. There is one
revolute joint and one passive detent. Each vane is rotated +90° relative
to the same shaft, so each reads the orientation while the local marble
takes a branch into that station's fixed catch wells. Control: replace
the bridging rod by separated stubs and give the far vane its own joint
and passive detent. Initialize the far bit opposite the near bit in the
control. There is no dynamic commanded near flip and no remote-force
logic. The two rod layouts do not have matched inertia.

For every run, inject one ball above the first station at t=0 and an
independent one above the other at t=1 s. Both events are fixed and
do not read any physics state. Both launch orders run without shaft
reset. A read needs vane contact, correct well receipt, >0.25 s floor
contact, no divider hit, and no shaft center crossing. Densities
1000/2500 kg/m³, both near shaft poses, and 960/1920/3840 Hz.

| Density | Shared shaft (same outputs) | Split shafts (opposed outputs) |
|---|---:|---:|
| 1000 | 12/12 | 12/12 |
| 2500 | 12/12 | 12/12 |

The minimum old-side angle of the common shaft was 0.7262 rad, from
0.7854 initially. Both controls behaved as predicted: split shafts
never correlated outputs under opposite initialization, and
non-colliding vanes (mass preserved) produced zero well receipts
in 48 runs. This tests two nondestructive read-only accesses, not a
write, automatic repeat circulation, mechanical actuation, or
manufacturable 130 mm shaft rigidity. The marble balls are supplied
at fixed test times by the fixture. No write or release artifact from
another model is credited here.

Reproduce:
`UMC_REPO=/path/to/umc node shaft.mjs > runs.json`
`NO_VANE=1 UMC_REPO=/path/to/umc node shaft.mjs > no-vane.json`.
