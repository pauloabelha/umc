# The follower alone resets the balanced gate in the dry fixture

Remove gate torsion entirely. The mechanical link transmits opening
from the descending pad and closing from the preloaded follower after
pad release. All six frozen dry solid/pad/rod cases pass.

| Rate | Minimum solid hold angle | Peak solid overlap | Peak solid bearing error | Worst solid angle with pad ≥10 mm up |
| ---: | ---: | ---: | ---: | ---: |
| 960 Hz | 78.99° | 0.199 mm | 0.236 mm | 0.012° |
| 1920 Hz | 79.13° | 0.186 mm | 0.116 mm | <0.001° |

The rod cuts retain the pad–follower stroke but do not turn the gate.
The pad cuts produce no drive and do not turn the gate. The follower
force cuts keep the gate open at about 82.07° after the pad withdraws,
with the carriage stranded 9.2 mm down, despite attaining at least
82° in every hold window. This distinguishes the source of reset
from a gate that can merely be opened. Bearing margin is only 0.014 mm
in the 960 Hz intact trial.

This is the prescribed empty pad fixture, not an integrated lift,
a loaded gate test, a supported handoff, or hardware validation.
Next qualify a unilateral solid stop as an independent seat for the
closed gate: use a fixed, predeclared contact load, retain the intact
dry comparison, and remove only the stop to distinguish its actual
load path from support by the hinge joint's angular limit. Use the
expected direction of ball load derived from the real track geometry;
a closing load should engage the stop, while an opening load must
not be credited to it. No toy-scale fit was measured.

Reproduce from the repository root:
```sh
cd research/shared-toggle/lift-link-dock
node probe.mjs --reset-sweep > /tmp/umc-link-reset.json
sha256sum -c reset.sha256
node check-reset.mjs /tmp/umc-link-reset.json
```
