# Directed lateral finger, held-out grid: rejected for solver contact

Replace the round stationary finger by a fixed box whose upper face is
inclined 0.55 rad to send contact outward in +z. The moving pocket and
axial slot are unchanged. At mirror finger locations the analytic
clearance in z is 1.689 mm, above the prospective empty sweep bound
of 1.6 mm. By disjoint z intervals it does not depend on rotation.
The test also requires **zero arm/finger solver contacts**; that stricter
condition is not inferred from nominal shape disjointness.

Grid: both initial states, longitudinal offsets −3, −2, 0, +2, +3 mm,
independent axial offsets −1.5, 0, +1.5 mm, three integration rates,
active fixed guide and matched non-colliding guide. No ball-based force.

| Hz | Ball exits + post-release settlement (before arm-contact veto) | Zero arm/guide solver contact | Matched sensor exits |
|---|---:|---:|---:|
| 960 | 15/30 | 0/30 | 0/30 |
| 1920 | 27/30 | 0/30 | 0/30 |
| 3840 | 30/30 | 0/30 | 0/30 |

Every enabled case logs an arm/guide solver contact at the **first step**,
well before ball/guide contact around 0.457 s. Though only observed in the
solver, this makes the candidate inadmissible; all 90 enabled cases fail
the full gate. It also illustrates why a nominal geometry check is
necessary but not enough. The 27/30 and 30/30 are not an improvement claim
over the earlier sphere, which used a smaller perturbation grid. To pursue
a directed guide, shrink its projection into the slot or widen the axial
clearance while preserving ball support, then screen both empty motion
and solver contacts at the locked settings before running any loaded
trial. No common inlet or repeat sequence tested.

Reproduce `UMC_REPO=/path/to/umc node guide.mjs > rerun.json`.
All 180 outcomes are in runs.json. The `pass` field reports the
release/settlement test alone; full acceptance also requires
`firstArmFinger === null`.
