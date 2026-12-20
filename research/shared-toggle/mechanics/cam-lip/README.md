# Empty cam-opened lip: blocked before loading

This is a physical revolute lip on a kinematically driven carriage,
a test fixture. It is not attached to the production rocker. The motor
drives the carriage at constant +120 mm/s, a stationary sloping roof
contacts a round lever tip, and a state-only torsional spring returns
the lip. A fixture moves the carrier; it never issues an opening or
closure command. The sensor arm changes only the cam collider response.

| Hz | Active first tip contact | Peak opening | Unintended contact | Pass |
| --: | --: | --: | --: | --: |
| 960 | 0.598 s | 0.0583 rad | yes | no |
| 1920 | 0.606 s | 0.0535 rad | yes | no |
| 3840 | 0.604 s | 0.0514 rad | yes | no |

Fixture midpoint is reached at 0.5 s. All three sensor controls stay
closed. The prospective opening threshold was 0.25 rad. Since the
empty fixture failed, we did not load a ball or evaluate reset. The
brace occupies z=0–22 mm and the cam z=18–32 mm, so they lack an axial
clearance separation. That is one physical interference candidate;
this screen logs unexpected contact as an aggregate rather than
identifying the pair. A new prototype should first make cam/contact
faces visible and provide analogous measured clearance for all
nonactuating surfaces rather than changing spring stiffness to pass.
No geometry was changed after the test.

Reproduce from the existing UMC repository root:
`node /path/to/lip.mjs > empty.json`. The frozen protocol, code
and all six cases with downsampled trajectories are alongside.

The branch preserves the full empty JSON receipt losslessly as
`empty.json.gz` (decompress before comparing the rerun).
