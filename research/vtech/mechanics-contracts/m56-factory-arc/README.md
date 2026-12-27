# T-04 projected factory-arc inlet sensitivity

27 December 2026. **L0 candidate only.** The isolated track does not test
the M-56 field, its capture/release, any stock connector, or a full sorter.

## Geometry traced to the manufacturer

The [factory A3/D3 fixture](../m56-factory-fixture/README.md) uses the lime
T-04 curve on the near path, not the mixed-source proxy T-17. The
[French factory construction guide, PDF p.5, step 3-4](https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=5)
(pdf SHA-256
209c9db1c829e0b93926b111990f88f7eb9bfcf6d2f15c59714a958ca4e5b0b6)
shows T-04 between A3's west edge and C1's north edge. In cell coordinates
(column, row), the respective edge midpoints are (2, 0.5) and (0.5, 2).
The horizontal displacement is (-1.5, +1.5) cells. This identifies a
quarter-turn projection with perpendicular port normals; it does not give
the precise rail cross-section, profile, drop, direction, or support fit.

The isolated candidate assumes A3 to C1, normalized to entry tangent +x
and exit tangent +z. A circular arc of radius 1.5 cells is an explicit
interpolation hypothesis; four or eight straight collision sections sample
that arc with an assumed bed drop of 0, 0.2 or 0.4 cells. Width 0.82,
wall height 0.32, mass, friction and pitch are inherited model assumptions,
not VTech measurements. For comparison the old isolated T-04 model's
centerline displacement was (1.07, 1.2), rather than the plan-based (1.5, 1.5).

## Predefined screen

For each segment count, drop and timestep (480, 960, 1920 Hz), run both
materials at speeds 0.25, 0.35, 0.50 m/s and lateral offsets -0.06, 0,
+0.06 cells: 324 cases per interface convention. No magnetic force. Start
near the channel entrance; do not repair or steer. Pass requires the
first forward crossing of the outlet plane within the declared aperture
and at a positive outward velocity, within four seconds. Test two
conventions independently: local first/last polygon chord vectors versus
the analytic arc tangent vectors at the source-plan ports. The latter
preserves the hypothesized mating direction instead of tilting the input
to suit collision discretization. Each screen adds 18 middle-segment
removal negative controls. A pass is a sampled first exit, not readiness,
collision-free stock fit, or a compositional port envelope.

## Results

| Assumed drop (cells) | Chord inlet/outlet | Plan-tangent inlet/outlet |
|---:|---:|---:|
| 0 | 20 / 108 | 20 / 108 |
| 0.2 | 108 / 108 | 106 / 108 |
| 0.4 | 108 / 108 | 104 / 108 |
| All | 236 / 324 | 230 / 324 |
| Removed section | 0 / 18 | 0 / 18 |

All six descending-track discrepancies use four collision sections, at
the highest tested speed. A matched 2×2 intervention crosses the inlet
convention with the outlet convention on those six inputs (24 trials):
both chord-inlet variants pass 6/6; both plan-tangent-inlet variants time
out 6/6. Thus changing the sampled **entry** direction, not merely the
output monitor, causes these failures in the model. The observations
preserve final positions and successful crossings. The eight-section
candidate passes all 108 descending cases with plan tangents, across the
three sampled timesteps. Zero-drop failures remain. This is not a
convergence proof or a reason to select a favorable timestep, particular
drop or collision mesh for certification.

**Next:** the actual T-04 inlet trajectory must come from its mating
B-01 and the full common release path. Measure elevation and cross-section
and observe the complete port state (position, velocity, angular velocity).
Only then use the measured exit set as the next component's input. No
change to production simulation, proofs or stock qualification is warranted.

## Reproduce

These files contain the exact frozen catalog from main
ddd8cb68195b850ca7cec14582a9f17c5da62732,
research/vtech/lab/m56/catalog.mjs (Git blob
b8f8ffe50c7eeb380dffea1d0d38dffb754ba598).
Run with Node v24.24.0 and @dimforge/rapier3d-compat 0.20.0,
using the repository dependencies.

```sh
sha256sum -c SHA256SUMS
node arc-screen.mjs chord > chord.jsonl
node arc-screen.mjs port > port.jsonl
node arc-screen.mjs isolate > isolate.jsonl
for mode in chord port isolate; do
  gzip -dc "$mode.jsonl.gz" | cmp - "$mode.jsonl"
done
```

All outcomes, including timeout and fall, are retained verbatim in the
compressed JSONL files.
