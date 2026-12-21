# Preload fixed reset, but the solid dock still under-opens

The unchanged six-world fixture was rerun with the preregistered physical
preload proxy. Both pad cuts and both rod cuts now pass the complete
cut conditions. In the intact runs the gate is effectively closed
above 10 mm (worst 0.00144°), where the follower is within 0.001 mm of
reset. The pad disengages, showing at least 5.90 mm separation above
15 mm height. No new opening command or height clamp was added.

| Rate | Min dock angle | Max pad overlap | Max pin error | Intact |
|---|---:|---:|---:|---|
| 960 Hz | 72.85° | 0.713 mm | 0.349 mm | Fail |
| 1920 Hz | 73.94° | 0.684 mm | 0.173 mm | Fail |

Both rates miss the frozen 75° and 0.25 mm overlap gates; 960 Hz also
misses the 0.25 mm bearing gate. Removing the rod leaves the gate shut
but allows follower movement with at most 0.209 mm pad overlap. Hence
the remaining contact problem tracks the coupled load, not just the 1 g
follower or the old static sag. Peak contact impulses are not direct
bench force measurements; the traces include them and the modeled
spring force for later comparison. Increasing depression or weakening
criteria would not close the identified evidence gap.

Next isolate the gate's closing load without changing carriage reset:
measure quasi-static force at the follower versus angle with gate
spring present and disconnected, then bound the minimum return torque
needed under marble impact before picking a smaller spring or a
different passive mechanical advantage. No marble or full tray/rail
clearance claims; the reset and opening gates are separate.

From repository root:

```sh
node research/shared-toggle/lift-link-dock/probe.mjs --preload > /tmp/umc-link-preload.json
(cd /tmp && sha256sum -c "$OLDPWD/research/shared-toggle/lift-link-dock/preload.sha256")
```
