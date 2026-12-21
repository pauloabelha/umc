# Three levers do not make a three-piece machine

In the 150-mm staged one-arm layout, a powered return on the two Common
edges alone cannot realize all calls. **Six separate internal connections**
are exercised. If we use independent, one-cell ferry tiers for every
edge, the extremely optimistic budget is **28 tiers at equal station
heights, or 26 at the best whole-cell heights**. This is for one shared
switch, before supports, crossings, merges, and external transport.

| Outlet to next feed | Traversals sampled | Tiers, equal datums |
|---|---:|---:|
| X.Common to ZA | 128 | 2 |
| X.Long to ZA | 64 | 6 |
| Y.Common to ZB | 192 | 3 |
| Y.Short to XB | 128 | 8 |
| Z.Common to YA | 192 | 2 |
| Z.Long to YB | 64 | 7 |

The receipt counts all traversals, not just those in the first two legs
of Through. It credits each edge with its largest head across all
samples, gives each tier 60 mm net, and allows lossless connectors.
The demands are for a stationary staged re-entry, not an optimized
moving receiver. Whole-cell datum changes shift each edge requirement
by an integer number of tiers.

**Why height optimization cannot go below 26.** Follow X.Long →
Z.Long → Y.Short back to X, and separately follow Y.Common → Z.Common
back to Y. Translation of the stations cancels around each closed
walk. Their rounded demands sum to 21 and 5 tiers, and they share
no edges. Counts on all remaining edges are nonnegative. A witness
with Y one cell and Z three cells below X attains 26 in the relaxed
model, using 0, 3, 1, 9, 4, 9 tiers in table order. The search also
finds that 9 is the smallest peak among 26-tier allocations.

This is a conditional parts-budget counterexample to the independent
stack shortcut, not a lower bound on the kit, powered lift work, or
a direct measurement of a ferry. A shared transport carrying caller
identity, a taller lifting mechanism, or a different moving entry can
evade assumptions here. Moving a station may also make the real
geometry worse. There is no mechanical witness at the chosen datums.

Reproduce on the same pinned source and dependencies as the
[150-mm rerun](../return-cycle-150/README.md):
`set -o pipefail; bash replay.sh /path/to/checkout | cmp receipt.json -`.
