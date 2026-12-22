# Collision-free setup fixes the rod-cut artifact, not the intact rebound

The 0.04 rad start has a 0.03147 mm analytical side-weight gap and
0.20875 mm initial follower stroke. Both rod-cut worlds now stay
at 2.292° throughout the run with zero seat impulse. The 0 rad controls
strike the stop on startup and run to 83.08°. The frozen artifact
diagnostic passes at both rates.

| Hz | Rod cut, max angle: old → clear | Rod cut, peak early seat impulse: old → clear | Intact worst away-stroke: old → clear |
| ---: | ---: | ---: | ---: |
| 960 | 83.08° → 2.29° | 1.787 µN·s → 0 | 0.27990 → 0.27992 mm |
| 1920 | 83.08° → 2.29° | 1.366 µN·s → 0 | 0.27632 → 0.27630 mm |

The two clear pad cuts also pass. Both intact worlds still fail the
0.25 mm away-stroke limit. Their largest away-stroke is 12.50 ms
(960 Hz) or 15.10 ms (1920 Hz) after the last detected seat impulse;
no seat impulse is present at the peak. Initialization is therefore
not an explanation for the intact miss. The timing is consistent with
rebound and does not by itself isolate its mechanical cause. No
marble entered the system.

The next smallest geometry test is a modest upstream setback of the
seat face, preserving the collision-free start and all existing
spring, pad and collision rules. An extra 0.15 mm corresponds to
roughly 0.48–0.72° of clearance at 12–18 mm above the axis;
near closed, the guide moves about 5.2 mm/rad. This order-of-magnitude
estimate suggests a 0.044–0.065 mm static stroke reduction, not a
promise that the dynamic peak will fall. Check the matched loaded
static controls first: the seat must still carry closing load before
the backup engages. Then require all six intact/cut dynamic passes
before adding a marble.

Reproduce from the repository root:
```sh
cd research/shared-toggle/lift-link-dock
node probe.mjs --start-sweep > /tmp/umc-link-start.json
sha256sum -c start.sha256
```
