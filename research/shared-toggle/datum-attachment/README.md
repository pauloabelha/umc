# Rear annular seat clashes with the modeled discharge tray

The frozen custom flange is an explicit backing seat, not a hole-only
variation. Reject it: rotor-local point (0,14,-30) mm is 1 mm inside
the flange and at least 1.244 mm inside the actual out-floor collider
for the whole specified relative translation cube. The two parts
intersect by positive volume, rather than merely having overlapping
bounding boxes. The control that removes flange material at y≥12 mm
excludes that point only, so it does not qualify a truncated seat.

The fixed bridge witness (12,0,-27.5) mm missed strict qualification:
its nominal half-millimeter depth is consumed exactly by tolerance.
Preserve the original nonzero exit. The separate observation-only
script removes the throw and reports the predeclared margins unchanged.
Analytically, changing the observation point (not the geometry) to
(12,0,-27.25) could recover a strictly interior local bridge witness,
but would not fix the opposing discharge clash. No frame attachment,
bearing fastening, conservative loaded transition, or hardware is
asserted. No motion was run.

From this directory:
```sh
sha256sum -c frozen.sha256
sha256sum -c observer.sha256
! bash reproduce.sh /path/to/umc   # deliberate frozen failure
bash observe.sh /path/to/umc | cmp - receipt.json
```
