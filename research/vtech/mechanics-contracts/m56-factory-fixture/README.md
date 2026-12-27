# M-56: source-defined factory fixture and observation boundaries

27 December 2026. Manufacturer assembly evidence, not a physical trial
or validated CAD. The aim is to replace the mixed-source receiver proxy
with an independently checkable stock assembly.

## Factory installation A: A3 / D3

Source: VTech 80-571600 [construction plans, PDF p.16, printed p.15](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=16),
steps 3-3 and 3-4. Inspect both the parts list and the exploded and grid
views. Coordinates below are the manufacturer's plan cells, not
invented 3D port positions.

| Step | Stock part | Count | Plan / observation |
|---|---|---:|---|
| 3-3 | B-01 blue | 3 | A3, A5, D3 |
| 3-3 | M-56 yellow | 1 | A3–D3, with end mount orientation |
| 3-3 | T-02 orange | 1 | A3–A5 |
| 3-3 | M-62 | 1 | Decoration on T-02, not a transport assumption |
| 3-4 | B-01 blue | 3 | C1, F1, F3 |
| 3-4 | T-04 lime | 1 | A3-side bend toward C1 |
| 3-4 | M-07 orange | 1 | C1–F1 |
| 3-4 | T-02 orange | 1 | F1–F3 |
| 3-4 | T-06 gray | 1 | D3-side approach to F3 |

A topological reading of the illustrated placement is:
```text
A5 — T-02 — A3 — M-56 — D3 — T-06 — F3
               |                     |
              T-04                  T-02
               |                     |
              C1 ————— M-07 ——————— F1
```

The lines indicate visually adjacent installed tracks, not certified directed
ports. Both apparent routes approach F3; the plan alone does not establish
its internal routing, whether both traversals are possible, or their timing.
The greyed-out earlier assembly also matters: do not infer supports,
gravity-compatible elevations or standalone functionality by detaching
only the highlighted parts.

## Independent stock experiment, not yet run

Build the manufacturer sequence unchanged, including prior support and
approach parts. Use the supplied ordinary and metal-core marbles. Mark one
common upstream release location on the assembled approach (not a manually
held ball already under the bar); verify the launch is admitted naturally.
Use synchronized, non-contact observations of:

1. the entry and M-56 near mount;
2. the A3-side T-04, before C1 (local observation N);
3. the D3-side T-06, before F3 (local observation F);
4. the F3 region, to record possible reconvergence or jam;
5. readiness for the next trial, without manually clearing a pending ball.

Initially establish the material-to-route mapping by observation. The
candidate material sorter requires a distinct first local output for each
class, exactly once, and no hidden external intervention. Do not score
a roll beyond F3 as proof of sorting: the two histories might reach the
same downstream location. Record first crossing, either wrong or absent
crossing, both crossings, late crossing, stranding, and readiness separately.
Freeze the mapping and inlet domain before an independent repeated trial.
Then test consecutive and mixed admissions under the same conditions.
Do not treat these observations as a mathematical certification of all
trajectories or a guarantee of every manufactured kit.

## Factory installation B: F7 / I7, separate assembly

Source: [PDF p.21, printed p.20](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=21), steps 3-13 and 3-14.
The distinct later installation has T-15 approach, B-01/B-02 support,
T-17 lower curve at F7, M-56 mounted over F7–I7 between B-02 and B-05,
and T-04 continuation toward J9. It must not be merged with installation A
in a claimed manufacturer fixture.

The currently simulated B-01 straight receiver plus proxy T-17 lower
path combines inferred geometry from these distinct assemblies. It remains
a physics candidate, not an exact reproduction of either factory fixture.
The [lower stall audit](../m56-lower-stall/README.md) found sensitivity
at the proxy T-17's segmented wall contact; the factory A fixture offers
a source-defined alternative geometry target (T-04), not a reason to
discard the failures, transplant a T-17, or tune to the desired result.
No change to physics, proofs, rate estimates, or production rendering
is made by this document.
