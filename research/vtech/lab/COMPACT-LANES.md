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
