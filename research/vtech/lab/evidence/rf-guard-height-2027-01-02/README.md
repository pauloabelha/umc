# RF-based two-bit DECJZ: parent-boundary height relaxation

2 January 2027. The two actual nominal RF placements (126 placed leaves each) are mounted, without admitting any marble, in a single parent-owned world by the new shared-world Component contract. No link between them is claimed. Their public socket points are the inputs to the existing generic height planner. The outer Merge M uses the local candidate custom passive Y geometry, not a measured stock T-16. A, B and M are rigid modules; A has elevation offset zero (gauge), B and M are translated. Internal placements are unchanged.

Five outer links come directly from `rfDecjz.wires` after removing public aliases. A modeled three-level wheel raises 0.18 m. The per-link minimum descent is 5 mm; requested extra headroom is 0, 25 or 50 mm. Two disjoint closed walks give lower bounds: B.R1 → B.FLIP (0.883197 m intrinsic rise) and A.R1 → M.left → M.out → A.FLIP (0.928197 m intrinsic rise including the Merge drop). Translation potentials cancel around a closed walk. Every other link has nonnegative required wheel count. This lower bound is for dedicated external link placements; sharing a physical return path changes the resource model and requires a separate proof. At reserve 0, the sum of bounds is 5+6=11 new wheels; at reserve 25 or 50 mm it is 6+6=12.

We evaluated 43,923 independent candidates (121 B offsets × 121 M offsets × 3 reserves; 10 mm lattice over ±0.6 m). Mounting components into the shared world is serialized. The same immutable height model was then evaluated sequentially and in four workers; all result objects match exactly, including slack. The grid attains the global height-only lower bounds:

| Reserve | Minimum outer wheels | Equal-minimum lattice points | Best minimum slack |
|---:|---:|---:|---:|
| 0 | 11 | 633 | 11.803 mm |
| 25 mm | 12 | 324 | 69.803 mm |
| 50 mm | 12 | 100 | 69.803 mm |

For 50 mm reserve, B offset −0.30 m and M offset −0.48 m give 0, 6, 0, 0, 6 added wheels along the five links in authored order. The complete actual RF internals retain their existing wheel counts. This is **not** a placement, collision check, connectivity claim or kinetic proof. Static vertical slack is not velocity, energy clearance, or demonstrated landing reliability. No physically connected DECJZ-from-RF is offered in the booklet yet. A parent still needs all five routes, complete port mating frames and continuous multi-module world observations. For each RF child the installed READ mouth resolves to a placed Merge frame; FLIP, R0, R1 and Done have measured-in-model points but no declared leaf port frame, so no orientation certificate is available for those sockets.

The small height grid is fast enough sequentially that the worker pool does not have a demonstrated benefit. Warm map timings varied (32 vs 47 ms in the first trial; 48 vs 45 ms on replay), and total four-worker times were worse both times (103 vs 48 ms, 140 vs 46 ms). The replay reproduces every non-timing field exactly; see `replay-timing.json`. Use the worker pool for larger or more expensive repeated batches, not as a default for small grids.

Run `node research/vtech/lab/evidence/rf-guard-height-2027-01-02/run.mjs` from the source root. Exact points, routes, row plans, arithmetic bounds, replayed candidate counts and one observed timing receipt are in `results.json`. No random tuning and no stock qualification.
