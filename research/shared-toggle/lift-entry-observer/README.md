# Contact is not entry, and entry is not delivery

The [previous frozen gate](../lift-fixed-feed/README.md) correctly remains
at zero. That observer assumed the center began inside the tray. We
added an independent read-only observer without changing one collision
in the original matrix: removing the observer fields reproduces
the frozen trace SHA-256 exactly.

The new observer commits entry only after the same marble crosses
the internal plane in the forward direction, in the named lane, with
prior tray floor contact and a plausible supported elevation.
It then watches for loss before discharge. Delivery also requires
contact with the correct fixed shelf and a supported outlet crossing.

| Physical case | New result | Count |
|---|---|---:|
| Bottom-dwell or 0.55 s arrivals | Supported delivery | 14 |
| Descending arrivals at 4.60 s | Never entered | 2 |
| Lower feed made non-solid | Never entered | 12 |
| Far stop alone made non-solid, bottom arrival | Entered, then lost | 2 |

The two far-stop cuts enter around 0.130 s and continue over the far
edge around 0.311 s, before the drive rises, at both time resolutions.
That matched mechanical control distinguishes the new detector from one
that accepts any eventual crossing or simply ignores early anomalies.
The entry and loss clocks are sampled, not exact contact times.
None of this cures a missed dock on descent or supplies buffer geometry.

To reproduce (requires the archived source digest and installed Rapier):
`d=$(mktemp -d); bash run.sh /path/to/research/checkout "$d" && node summary.mjs "$d" | cmp receipt.json -`.
