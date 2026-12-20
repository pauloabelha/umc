# Prior-width tandem bridge rejected for this arrival

All nominal physical separations are positive: 9.255 mm
between the two complete ferries, fixed parts vs plate down to
0.049354 mm by SAT, and 13.720/7.082 mm against the rotor swept
longitudinal bounds. The plate's top lips lie 20.90 mm apart with
a 0.3777 mm fall. But the measured first-ferry outlet predicts the
new counter marble arriving with its center at lateral coordinate
105.281–105.294 mm at the plate's high edge. This leaves only
5.215–5.228 mm to the edge of the copied 48-mm-wide plate, less
than the predeclared 11 mm full-radius allowance. That is a failure
of this conservative support screen, not evidence the actual
ball would necessarily fall. No dynamic trials ran in this arm.

The prospective follow-up widens one edge and restarts the static
gate; we do not weaken the frozen support criterion.

```sh
cd research/shared-toggle/counter-second-ferry
set -o pipefail
sha256sum -c static.sha256
node preflight.mjs > /tmp/tandem-clearance.json
# Exit 1 is expected; compare the preserved rejected receipt.
cmp /tmp/tandem-clearance.json clearance.json
```
