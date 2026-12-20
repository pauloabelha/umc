# A two-bit increment in the collision simulator

Eight nominal trials passed: each of four start states at 960 and 1920 Hz.
At `01`, the same ball left the low gate by carry, entered the high
gate and emerged with `10` retained. At `11`, both gates flipped to
`00` and the ball took the final overflow exit. At `00` and `10`,
it bypassed the high gate, which did not change. The recorded
states persisted for a further quarter of a second without reinsertion.
With the carry piece removed, the four matched control runs left at
the exposed low carry outlet and did not flip the high gate.

This is the open prefix of a counter, using the actual register
geometry and hinge observations. It is not the public closed counter's
geometry, continuous operation, tolerance qualification, or hardware.
The public route-only counter still has an abstract elevator and merge.
A physical successor needs to collect three genuine exits (the low
gate's complete outlet and both high-gate outlets), lift the same
ball back to the low inlet and demonstrate eight successive increments,
including the second wrap, in a single run. A cut must stop the relevant
path. Do not conflate a final overflow outlet with an actual return.

```sh
cd research/shared-toggle/counter-physical-frontier
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
