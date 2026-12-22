# Lift-link dock: dry qualification

**Current result:** a [0.15 mm upstream stop setback](SETBACK-RESULT.md)
holds the declared static closing load and passes the six empty
dynamic tests. Integrated track/tray clearance and ball passage are
not established. The [startup comparison](START-RESULT.md) isolates
a separate overlap artifact and preserves the intact dynamic misses.
See [preload](PRELOAD-RESULT.md),
[gate spring isolation](LOAD-RESULT.md), and [mass balance](BALANCE-RESULT.md)
for the intervening results.

## Original experiment: the tray pad released; the follower did not reset

The constrained rod's isolated dry success does not carry over to
the passive dock follower. The immutable 205 mm lift stroke separated
from the pad after docking, but the gate still opened too far away from
the dock. None of the six worlds met the full acceptance contract.

| Rate | Intact minimum dock opening | Intact opening above 10 mm | Pad-cut opening | Rod-cut displacement above 10 mm |
|---|---:|---:|---:|---:|
| 960 Hz | 74.38° | 32.24° | 29.95° | 7.935 mm |
| 1920 Hz | 75.42° | 32.40° | 30.06° | 7.935 mm |

The intact pad had positive vertical impulse in every window; after 15 mm
height its closest gap was over 9 mm. There were no unintended recorded
force paths. Intact worst overlap 0.552/0.530 mm exceeds the 0.25 mm cap.
Pin residual 0.271/0.125 mm exceeds the cap at 960 Hz. The rod cut always
kept the gate shut and the pad cut carried no impulse; those observations
do not rescue the controls, which also had to pass follower reset.

A simple explanation makes a distinct prediction. For the rod-cut
carriage, the declared acceleration spring's upright equilibrium before
the guide stop is +1 mm − 9.81/1100 m, or −7.918 mm. The arc-free cut
approaches that offset, and the intact linkage transfers part of the
sag into the gate. This is not a solver-frequency effect alone.
Increasing spring stiffness indiscriminately will likely increase the
dock force and change the overlap problem. Screen a physical
counterbalance or a force spring with independently selected preload and
incremental stiffness: establish static force at top and bottom,
including the gate and rod load; demonstrate reset without a pad at
both rates; retest the same overlap and dynamic windows before loading.
Do not shift the admission time or report this as an elevator or kit demo.

From repository root:

```sh
node research/shared-toggle/lift-link-dock/probe.mjs > /tmp/umc-link-dock.json
(cd /tmp && sha256sum -c "$OLDPWD/research/shared-toggle/lift-link-dock/raw.sha256")
```
