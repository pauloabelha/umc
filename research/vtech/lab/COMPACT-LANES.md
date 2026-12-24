# Compact conditional centreline routing experiment

The existing depth-lane construction assigns every connection a unique z lane.
This experiment keeps the exact same S/L sites, explicit merger modules,
terminal and launch station, and their fixed connections. It changes only
module x-order and permits a lane to be reused by disjoint closed x intervals
separated by at least four cells. Every inlet/outlet still owns a unique
vertical shaft. The high/low ramp planes and vertical segments are unchanged.
A deterministic reverse Cuthill–McKee order (undirected module adjacency,
minimum-degree tie broken by original order) reduces long horizontal edges.
No task output, source program or crossing trace informs placement.

| ROM words | Baseline bounds (x,y,z) | Reordered/reused bounds | Lanes | Bounding-box volume ratio |
|---|---|---|---:|---:|
| 2 | 8968 × 13405 × 3585 | 8968 × 2457 × 517 | 129 | 37.8× smaller |
| 4 | 16008 × 23869 × 6401 | 16008 × 2881 × 597 | 149 | 88.8× smaller |
| 8 | 37768 × 56317 × 15105 | 37768 × 10097 × 2153 | 538 | 39.1× smaller |

Powered ascent cell totals decline 5.46×, 8.29× and 5.58× respectively.
Bounding-box volumes are not piece count, material requirement, physical
energy or actual collision clearance. Even the smallest layout remains
too large to infer a buildable toy. These are candidate routes, not a UI
or production change. No claim of global optimality.

The checker validates the same physical module IDs, unique shaft positions,
seven segment endpoints, integer movement, high/low separation, reused-lane
interval disjointness and every original destination after explicit mergers.
An independent continuous segment-intersection calculation (including
noninteger crossings) additionally checked every cross-route segment pair
at all three sizes for the original-order and RCM variants: 863,121,280
segment-pair comparisons, zero intersections. Negative controls
cover crossing, separated parallel, half-cell crossing, overlapping collinear
segments, bad segment coordinates and a changed wire destination. The
exact candidate and receipts are reproducible with
`node research/vtech/lab/test-compact-lane-experiment.mjs`.
This is centreline evidence only; finite-width rail clearance, component
footprints, ports, support and repeated collision qualification remain open.

## Fixed-placement lane lower-bound certificates

For this routing model and the selected module order, the lane count
is already minimal under the 4-cell padded interval rule. At each
witness cut, every padded interval containing the cut needs a distinct
lane; the independently checked count matches the assigned lane count.
Sorted first-fit opens a new lane only if all existing lanes are active
at that start, which explains the matching witness. The theorem
`cut_lower_bound` in ../layout-proof/ReusedDepthLanes.lean formalizes
the finite lower bound (not the implementation of the allocator).

| ROM words | Original order / reused lane lower bound | Reordered lane lower bound | Reordered witness x |
|---:|---:|---:|---:|
| 2 | 563 | 129 | 2880 |
| 4 | 1007 | 149 | 4288 |
| 8 | 2375 | 538 | 21776 |
| 16 | 7031 | 2067 | 50320 |

The 16-word candidate has 11,200 routes and bounds 112008 × 38689 ×
8269 cells. Its topology/structural validation and cut witness passed;
unlike smaller candidates it was **not** part of the all-pairs
continuous intersection test. The explicit witness route IDs are in
lane-cut-witnesses.jsonl; reproduce with test-lane-cut.mjs.
Further lane-count improvement within this model requires a different
module order or spacing/routing model rather than a different coloring
of the same intervals. Not a global placement optimum or stock-fit result.

## Packed full-game routing experiment (24 December)

The exact existing 663,040-route game topology can now be reordered and
colored without constructing millions of JavaScript segment objects.
`compact-lane-packed.mjs` uses typed route arrays, a deduplicated CSR graph
for deterministic RCM ordering, and two binary heaps (active lane end and
free lane ID). Releasing all padded intervals ending at or before the
next start, then choosing the smallest free ID, produces the same result
as the original sorted first-fit allocator. Allocation takes O(R log R)
time and O(R) storage, instead of linearly scanning existing lanes for
each of R intervals. Maximum span is accumulated rather than spread
into a function call.

The frozen acceptance gate was exact endpoint and lane equality with
the existing object implementation for all 2/4/8/16-word test machines;
512 seeded random interval lists independently match naive first-fit.
All checks passed. For the full game, the independent verifier checked
unique shaft positions, all padded intervals, exact maximum span,
all original switch destinations and launch, and a matching cut witness.
Three corrupted small plans (duplicate shaft, overlapping lane,
changed endpoint) were rejected. The test also hashes every route
endpoint/lane and merger continuation. No simulation or computed
game transition is changed.

| Full game, 165,760 sites | Width | Height | Depth | Lane count |
|---|---:|---:|---:|---:|
| Current distinct-lane plan | 6,630,408 | 9,939,069 | 2,652,161 | 663,040 |
| Original order, reused | 6,630,408 | 7,951,541 | 1,658,397 | 414,599 |
| RCM, reused | 6,630,408 | 1,989,329 | 423,513 | 105,878 |

The latter is about 31.3 times smaller by bounding-envelope volume,
with about five times less vertical ascent per route. Both still require
an enormous lattice. The cut at x=4,360,608 witnesses the RCM lane count
under this fixed placement model; it is not a global placement lower
bound. On this cloud run RCM packed construction took 703 ms
(process RSS 442 MiB, including reference CPU and preceding tests).
These are indicative runtime observations, not a benchmark or browser
memory guarantee. The full game was checked structurally, not with
all-pairs continuous intersection or collisions. The earlier Lean
reused-lane theorem covers the separation model; the JS allocator is
not formally verified. This experiment is offline and deliberately
not wired into the front-page path. Actual VTech fit and lift, merger,
adapter and stock shared-switch mechanics remain unqualified.

Reproduce with Node 24: `node test-compact-lane-packed.mjs --game`.
The exact result receipt is `compact-lane-packed-receipt.jsonl`.
