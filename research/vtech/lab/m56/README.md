# M56 / B01 candidate: parameter sensitivity and repeated arrivals
27 December 2026. Research evidence only. Not a qualified VTech stock assembly.

## Model and limits
The archived physics source is an experimental derivative of UMC main
`e6d4bdaa9fcb404d9b139b9d1e0afbe9df5fd687` (original physics blob
`6aa4f12d88dc57149ea5b515a22b698102b5d415`). Rapier 0.20.0,
Node 24.24.0, step 1/960 s. Gravity, contact and magnetic attraction
determine trajectories; no destination assignment, steering or reset.
The candidate uses the M56 bar and an inferred straight B01 receiver,
plus a separate inferred T17 lower path. The clips and support shells are
not physical colliders. The precise stock internal geometry, magnetic
field, real capture and complete port mating have not been measured.
The nominal tests initialize just beneath the bar; free-approach
tests initialize farther below it, but do not reproduce a documented
stock feeder. Parameters are cell-model sensitivities, not measured
manufacturing tolerances. Output is a measured crossing of a model
aperture, not proof of onward stock assembly compatibility.

Sources:
- [Manufacturer French build manual, p.4 step 3-3](https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf)
- [UK manufacturer manual, p.7: two mounting buckles and correct orientation](https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7)
- [VTech AU 5716 photos, assembled and close-up](https://www.vtech.com.au/product/detail/21287/Marble_Rush_Magnetic_Dino_Adventure)
- [Manufacturer FAQ: ordinary marbles not attracted by magnetic features](https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set)

## Results (every failure retained)
- Full factorial 3^8: 6,561 parameter configurations, 13,122 launches.
  2,845 configurations passed both materials; 3,716 passed one.
- Two entire slices passed both training cases for all 243 remaining
  combinations: (field, sigma, receiver clearance) = (9, .30, .90)
  and (12, .24, .90). The former was chosen for additional tests.
- Initial 3-candidate holdout 118/120, original mixed 27/27 sequences
  (108/108 marbles).
- Frozen center given in basin-protocol.json:
  - 27 neighboring points, 486 cases: 477/486.
  - Expanded speed/offset: 190/198; metal 99/99, ordinary 91/99.
  - Simultaneous four-parameter perturbations: 128/128.
  - Field off: 18/18 both materials take the ordinary route;
    no far exit. Positive control requires the far exit for metal.
  - 80 four-ball mixed sequences, all 16 material orders and five
    interarrival intervals: 320/320.
  - Free approach: 60/60 at gaps .05 and .10; 108/150 overall.
    The .30 and .40 gaps give 0/15 metal successes each.
  - Randomized long streams without resets: 236/240, 9/12 entire
    streams. The four individual failing inputs pass when replayed
    alone. But two prior ordinary inputs stall alone; a subsequent
    ball can dislodge them and then fail itself.
  - Greater arrival spacing alone does not fix all failures:
    57/60 for each of .75, 1.25 and 2.0 s on three failing streams.
    Positive ball-ball contact impulses for seed 1011 identify the
    two following ordinary balls striking a stalled predecessor at
    its lower-path inlet, even at 1.25 s spacing.
  - Narrowed envelope with new seeds 2001–2012: 238/240, 10/12
    full streams. Two metal failures remain.

The result is a promising *model* plateau, not a certification.
The research next step is to establish the real M56 capture-and-release
interface and inspect lower-path inlet stalls; a contract must require
actual clearance of that interface, not merely elapsed time. Do not
discard the broad-envelope failures or infer stock reliability from
these deterministic parameter sweeps.

## Reproduction
Install the pinned dependency with `npm install`. Run `python audit.py`
to verify the archived data and summaries. To reproduce, use a fresh
copy; commands overwrite result logs:
```sh
bash run-grid.sh
node grid.mjs --anchor > grid-anchor.jsonl
node mixed-validate.mjs > grid-mixed.jsonl
for mode in local stress tolerance negative sequence; do
  node basin-test.mjs "$mode" > "basin-$mode.jsonl"
done
for name in approach stream replay replay-2s antecedent collision envelope; do
  node "basin-$name.mjs" > "basin-$name.jsonl"
done
python audit.py
```
The random streams use fixed PRNG seeds. The test harness logs individual
aperture crossings, acceptance, expected result and pass status. The
single-launch grid stops at the first valid crossing; the stronger basin
tests run until the allotted horizon and require exactly one correct
crossing. Counts reflect deterministic modeled trials, not independent
physical experiments or statistical confidence bounds.

## Interactive receipt clarification

The live score is exactly-one-correct outlet within 4 s divided by all launch
requests in the current run, including explicitly refused requests. Refusals,
queued requests, admitted marbles, pending traversals and failed traversals are
shown separately. No failed admission is retried automatically. The approach
gap is used for both occupancy checking and initial collider placement.
Run `node test-receipt.mjs` from this directory for duplicate launch,
selected-gap guard, field-off, late/duplicate exit and receipt accounting tests.
The archived grid evidence remains unchanged and uses its recorded protocol;
these UI/feeder corrections add no stock-hardware qualification.

## VTech part appearance

The [shared display recipe](part-appearance.mjs) follows the two downward-facing
buckles in the 571603 manual on page 7. The VTech AU close-up shows an amber
transparent rail, a dark strip with gold chevrons and white magnet markings,
and a gray curved catch. The markings are redrawn procedurally. The printed
rib heights, buckle sections, deck slots and edge radii are visual estimates.

The M-56 underside is registered to the frozen contact box. Both end loops
open along the rail axis, leaving the approach and discharge visible. T-17
uses the original bed stations, with a smooth display sweep between them.
The blue B-01 collar occupies the first straight span. The long downstream
bed is an inferred collector. Its length does not imply a stock block of
that size. Only the separate laboratory fixture includes the projected
tower and base shells. The compact room schematic fits the rail skin to
its own envelope and has no authority over the physical layout.

Switch to **Colliders** for the exact box contacts. Buckles, deck openings
and trim do not enter the dynamics. Stock fit still needs measurements of
the clear bore and latch depth at both ends, the feed and receiver sockets,
the signed rail pitch, T-17 profile and the magnetic field.

Run `node test-part-appearance.mjs` here. It checks all 31 original contact
boxes and their transforms, the three matching lab and booklet leaves,
and the distance from simulated spheres to the visible buckle triangles.
The minimum sampled clearance in 40 mm model cells was 0.0318 for 18
isolated launches (both materials, three local speeds, three offsets).
For a continuous B, C, C, B sequence the minima were 0.0112 after the
M-18 barrel and 0.0685 after M-08 for each initial bit. These are sampled
rendering checks at the simulator step, with no claim of continuous or
stock clearance. Run `node test-receipt.mjs` for the routing checks.
