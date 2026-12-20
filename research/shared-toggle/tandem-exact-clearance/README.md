# One nominal tandem handoff with a passive plate

Exact, all-phase rotor z separation is +13.720 and +7.082 mm,
using every transformed child-box corner and verified drive base pose.
The finest static SAT separation is ~0.049 mm, not a manufacturable
tolerance. The previous conservative swept-sphere gate remains
recorded as failed; its false negative did not change the geometry.

Two ferries are present in both arms. With only the plate removed,
the result reproduces the archived spaced tandem stall. With the
plate installed, blind mouth and first rotor snapshots match; first
crest follows at 5.195833 s, second inlet at 5.266667 s, second rotor
contact at 5.417708 s, and second crest at 9.205208 s. The upper COM
is +13.417 mm, still 59.583 mm below the initialized +73 mm.

The plate-installed intervention enabled the observed downstream
handoff for this pose and wheel phase, but the sampled solver
contact observer did not record a bridge/plate contact, so direct
contact with that part is not established. Actual second rotor
contacts are recorded. No inference is made about why a plate hit
is missing, other phases, reinsertion, a closed loop, or hardware.

From checkout root:
```sh
D=research/shared-toggle/tandem-exact-clearance
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/check-clearance.sh" >/tmp/umc-check.json 2>/tmp/umc-exact.json
cmp "$D/clearance.json" /tmp/umc-check.json
cmp "$D/exact-z.json" /tmp/umc-exact.json
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```
