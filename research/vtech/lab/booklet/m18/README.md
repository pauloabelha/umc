# Barrel M-18

The [component](../mechanisms/assembly.mjs) has one inlet, a hinged
tray and one downhill T-08 receiver ending at `B.out`. Its [logical
rule](../mechanisms/contracts.mjs) holds one B or C and releases a mixed
pair. The [physical installer](dynamics.mjs) uses a gravity-loaded scoop
on a revolute joint. The counterweight, stops and friction stay fixed.
The only retained state is the state of the bodies. A second arrival
can tip the tray if the combined load overcomes the restoring torque.
A terminal observer checks the positive crossing of the receiver after
contact, then waits for the hinge to settle before another admission.

The [5194 inventory, page 2](../../../../../references/vtech/super-action-5194-build.pdf#page=2)
constrains the visible scoop and supports. It does not determine the
mass distribution, clear lip width, actual stop angles, friction, bearing
losses, receiver alignment or release envelope. Measure those, and the
masses and diameters of both marbles, before claiming stock behavior.
The yellow housing stays on the fixed side of the hinge. The green
tray, its collider view and its lattice rotate together.

## What changed

At the common 21.6 mm diameter the tapered tray jammed on the third
pair BC, BC, CB. A 48 mm broad end gives the two spheres about 2 mm
clearance after subtracting wall thickness. The existing counterweight
and stops remain. A shallower receiver feeds the sorter. The earlier
candidate remains available as `barrelSettings`. Its [isolated
records](original-receipt.jsonl) and previous failures still apply.

| Experiment | Measured result |
| --- | --- |
| [Isolated tray and receiver](mouth.jsonl) | 24 of 27 grid points passed the six-pair sequence. All 18 points in the two lower balance-height planes passed. Three first marbles escaped elsewhere. |
| Fixed candidate, fresh offsets and times | 288/288 pairs passed in 24 retained worlds. A centered world completed 32/32. Both receiver removals failed. |
| Outside the mixed-pair contract | BB stayed in the tray. CC discharged 12/12 pairs. The hinge responds to load and cannot validate the identities of both marbles. |
| [merge3 → B → X](feed.jsonl) | 31/36 pilot pairs, then 36/36 across the revised receiver grid. One centered stream passed 12/12. All three cuts prevented completion. |
| Coupled holdout | 94/95 attempted pairs passed. On pair 11 of the last stream, CB from left-left at ±1 mm and 142 mm approach, both reached X.control. The final request was skipped. |

A working isolated tray therefore leaves an open sorting problem.
The narrower 36 mm receiver in the coupled experiment and the 40 mm
isolated receiver have different exit envelopes. Neither is a stock
measurement. The [upper merges and powered return](../returns/README.md)
are tested separately.

## Reproduction

Run from this directory with locked dependencies and Node 24.
The [protocol](PROTOCOL.md) gives all units, acceptance rules and deadlines.
The full commands emit each raw JSON record including failures.

```sh
node test-mouth.mjs quick
node test-mouth.mjs | cmp - mouth.jsonl
(node test-feed.mjs pilot && node test-feed.mjs) | cmp - feed.jsonl
```
