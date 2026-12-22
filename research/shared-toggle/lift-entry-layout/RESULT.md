# Three small cuts make room for the dock and tray

Adding the dry-qualified gate to the old feed and tray would introduce
three independent interference classes. A stationary ramp intersects
the original tray floor by 0.179 mm at bottom. It also intersects both
original tray side walls at a 3.203 mm lift height (−0.07574 mm largest
separating-axis gap). At a 45° gate pose the cross-shaft intersects
both feed rails by a 0.414 mm separating-axis deficit. Fixed-versus-
kinematic simulation alone would not establish that these pieces fit.

| Tray-floor leading trim | Feed-rail top trim | Tray-side leading trim | Nominal veto pairs |
| --- | --- | --- | --- |
| None | None | None | 5 |
| 0.50 mm | None | None | 4 |
| None | 1.00 mm | None | 3 |
| 0.50 mm | 1.00 mm | None | 2 |
| 0.50 mm | 1.00 mm | 0.50 mm each | **0** |

The final candidate clears the floor and both wall joins while keeping
their far ends. It clears the shaft without shifting the feed-rail
bottom. All 64 rotor/translation pairs certify the continuous
nominal motion envelopes with lower bound ≥0.1363 mm; all 32
side-only pairs clear by x with ≥7 mm. The last two wall misses
remain in the explicit untrimmed control.

For a pose interval, pick the best nominal separating axis from the
two box orientations (plus x). That direction is held fixed across
the interval. A rotated point moves by at most its radius times the
angle error, and a translated point moves by at most the height error.
Subtract both to obtain a conservative interval lower bound; bisect
when the required margin is not certified. The calculation is
floating-point with an explicit round-off guard, not an exact proof
or a fabrication tolerance envelope. No hidden solver exclusions,
observers, ball or physical build are involved. The test is only for
the declared ideal poses, so a dynamic build must also account for
bearing/guide error, the actual mounting, and unintended contact.

Next run the existing **empty** solid/pad-cut/rod-cut contracts at both
rates with these box definitions instantiated verbatim in the same
Rapier world as the qualified setback dock. Attach tray shell geometry
to the very same rigid body as its actuating pad, via the local-to-world
datum conversion. Preserve pad position, 205 mm height trace, force
and geometry of the side linkage. Instrument unintended contacts and
do not drop collision pairs. Only after the integrated dry gate passes
should the archived four arrivals be admitted. Separate intake, ride
and actual discharge results.

Reproduce from the repository root:
```sh
cd research/shared-toggle/lift-entry-layout
node audit.mjs > /tmp/umc-layout-audit.json
node audit.mjs --side-trim > /tmp/umc-layout-side.json
sha256sum -c raw.sha256
node check.mjs /tmp/umc-layout-audit.json /tmp/umc-layout-side.json
```
