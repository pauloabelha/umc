# Historical passive single-entry T-gate

The historical `scripts/test-t-gate-physics.js` defines eight repeated
exits for each initial state, with one disclosed software reentry after
each completed passage. It also tries GPU and other scales. This audit
recreates only CPU/reference scale in an isolated source copy, logging
solver contacts without changing integration: Rapier 0.20.0, 960 Hz,
lengthUnit=0.1 m, 12 solver iterations, 5 g 22 mm diameter marble,
gravity 9.81 m/s² and 1 g rocker. All 16 cases produced the original
bit's exit, one midpoint crossing, and the opposite hinge sign after
exit. Reentry resets marble pose but does not set the hinge. Not a
recirculating physical assembly; no wider coverage inferred.

First rocker contact was followed by ~145–148 ms of contact envelope
and ball detachment ~76–79 ms before public exit. Exit speeds were
0.479–0.483 m/s; ball COM height 10.94–10.97 mm. No explicit torque
function, motor or ideal software detent writes hinge state. The
dynamic divider carries 80% of 1 g at local +12.5 mm, putting nominal
COM 10 mm above the hinge. Gravity destabilizes upright and pushes
toward ±0.4 rad stops. Ideal static rise from either stop to midpoint
is 0.789 mm for this COM (about 7.7 µJ for the unloaded rocker,
without friction or impact). The ball exits along an open sloping
edge onto mirrored fixed rails; gravity no longer loads the rocker.
This avoids the prior U-pocket's requirement to separately extract
a captive ball after using sustained weight for the flip.

Next minimal blind test: key a second light paddle to the same shaft
in an axially separate, permanently open bypass channel. The
incoming ball must physically hit the paddle and leave through its
own fixed outlet in either current bit. If needed the paired raised
paddles on the axle passively choose contact, but merge only the
bypass lane. Test same geometry with an independently hinged
decoupled paddle: channel still passable, old branch bit retained
instead of complemented. Require independent blind exit followed by
complemented branch read, from both initial bits and with BB as well
as BR/RB words; count any jams or premature return. Unbuilt; shaft
inertia, preflip routing, coupling and repeated reset unqualified.

Reproduction from UMC repository root, with `D` set to this directory:
```sh
W=$(mktemp -d)
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
cp "$D/audit.mjs" "$W/"
python "$D/instrument.py" "$W"
node "$W/audit.mjs" > receipts.json
```
