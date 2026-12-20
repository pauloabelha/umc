# The height-matched tandem pose has solid intersections

The original first ferry and the second nominal input-matched placement
give 49 cross-stage static collider pairs. Exact oriented-box
separating-axis tests find four overlapping pairs:

| First | Second | Maximum signed axis separation |
|---|---|---:|
| out-floor | in-floor | −0.098 mm |
| out-floor | in-wall − | −0.730 mm |
| out-floor | in-wall + | −0.730 mm |
| out-wall − | in-wall − | −1.279 mm |

The values are maximum separations along normalized candidate axes,
not a measured depth of a material collision. Fixed objects can
overlap uncorrected in a simulator; proceeding would certify neither
assembly nor a handoff. The 0.05 mm gate stopped this pose before
rotor-envelope tests or marble placement: no installed or disconnected
populated run, and no timing or height-restoration claim. Other poses
and a fixed connector remain untested.

From checkout root, run:
```sh
D=research/shared-toggle/tandem-ferry-next
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```
