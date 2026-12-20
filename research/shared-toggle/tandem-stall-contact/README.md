# Dual-edge support at the unmodified tandem stall

An observer-only replay leaves the archived summary byte-identical.
All 480 installed-arm frames on (11.5, 12] s report both floor contact
manifolds. Their stored normal impulses are 108.949–108.962 and
110.015–110.030 µN·s (first out-floor, second in-floor respectively).
The first out-wall1 also reports contact but has zero recorded
normal impulse throughout. Solver distances respectively are
−0.11576, −0.18179 and −0.00469 mm. These are simulator manifold
impulses, not measured forces, and are not individual solver impulses.

Nearest points on the two OBBs at the final COM project to top edges
at z=660.000 and 681.000 mm, y=−57.2633 and −57.6429 mm, both at
x=−271.806 mm. The marble rests on both edges. There is a prospective
simple 21 mm bridge span with 0.380 mm fall (about 1.04°). This
local section does not require an extra descent to reach the second
edge, but bridge thickness, clearance, mounting, other approach
positions and powered capture were not evaluated.

From UMC root:
```sh
D=research/shared-toggle/tandem-stall-contact
bash "$D/reproduce.sh" >/tmp/tandem-stall-summary.json 2>/tmp/tandem-stall-terminal.json
cmp /tmp/tandem-stall-summary.json research/shared-toggle/tandem-spaced-next/receipts.json
gzip -dc "$D/terminal.json.gz" | cmp - /tmp/tandem-stall-terminal.json
```
