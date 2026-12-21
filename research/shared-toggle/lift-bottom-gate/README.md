# Contact-opened lift intake: four rejected isolated fixtures

Run `bash research/shared-toggle/lift-bottom-gate/replay.sh /tmp/gate-replay`
from the repository with its pinned Rapier dependency. This regenerates 96
raw rows and verifies each raw artifact. Protocol and variants were frozen
before their respective runs. The floor after the gate is a measurement
fixture, not a working tray. Neither these fixtures nor the observed gate
contacts demonstrate mechanical hardware.

| Revision | Solid-pad crossing | Pad cut | Decision |
| --- | --- | --- | --- |
| 1: original start | 3/8 all at 960 Hz; none at 1920 Hz | 0/8 | Reject. Contact helps some cases but resolution matters. First pad contact occurs during ascent, at about .797 s, rather than from the intended pushing side at startup. |
| 2: correct-side start | 8/8; both .55 s arrivals cross above .033 m | 8/8 | Reject. The gate stays at −.042 m in every mode. |
| 3: extended lower travel | 8/8, identical ball crossing times to the pad cut | 8/8 | Reject. Moving the lower limit moves the resting position but does not restore blocking. |
| 4: stronger explicitly configured joint | 8/8, identical ball crossing times to the pad cut | 8/8 | Reject. Slider stays near −.04193 m high in the cycle, not near its intended closed position. |

Barrier-sensor 4.60 s arrivals cross at 4.9646–4.9677 s, before
the 5.0 s lower station; the drive is already within .005 m of bottom
then. The 5.0 s time criterion and 10 mm height criterion are therefore
not equivalent. Do not substitute one for the other or count a plane
crossing as a supported handoff. Late revision 1 cases that pass the
single-rate checks do not qualify the design.

Next isolate translated joint anchors and spring equilibrium in empty
worlds before another ball run. Prefer explicit gravity or a calibrated
restoring element with two observed stable positions; test bottom actuator
contact and return with no ball, then restore the frozen crossing matrix
and require contact with the actual destination tray.
