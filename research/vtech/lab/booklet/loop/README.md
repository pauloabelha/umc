# From Bit to a circulating marble

[Booklet, pp. 1–7](../../../papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf#page=1) · [Wiring](assembly.mjs) · [Leaf interpreter and observers](index.mjs) · [Rigid bodies](dynamics.mjs) · [Ideal proofs](../audit/Boards.lean) · [Protocol](PROTOCOL.md)

## Loop

[Loop](simple.mjs) has no Bit and no external sockets. A single B or C starts at the wheel intake. After the lift it traverses four turns, three straights and one descending ramp before crossing the intake again. One circuit takes nine semantic rounds. The contact model measures the moving sphere independently. See [the cuts](test-simple.mjs) and [measured crossings](simple.jsonl). Removing the return prevents a first lap. Blocking any single joint on the second lap preserves the entire first lap. The physical obstruction follows a fixed timer.

## Reference One-Bit Loop and counter

The [one-wheel candidate](../compact/README.md) now runs in One-Bit Loop. The following six-wheel assembly remains available as a reproducible reference. The counter keeps the original short wheel. See the [short-wheel and counter tests](../discharge/README.md) for the rejected inlet revision.

Start One-Bit Loop at 1. The first marble tips A to the left. It passes three driven wheels and follows a ramp back to the funnel. At the neck, read 0. The next visit tips the same arm right. Cut the return and the arm still moves once, but no lap finishes. There is only one B (normal) marble. No C (control) marble is needed.

In the counter, start at 01 with the low bit A on the right. Watch 00 while the marble travels from A to the high bit B. The high rocker tips to 1. Wait until the marble is back at A to read 10. Its next lap skips B, preserving the 1 there.

## What the parts do

The piece IDs, named mouths, poses and transforms come from one [Circuit](../../../../../src/circuit.js). Its connection constructor checks coincident frames, opposite normals, unique output destinations and a common up axis. A captured drop names the release plane within the receiving aperture. The physical runner does not use graph connections to move the ball. It integrates all colliders in one gravity field, and each powered axle follows a fixed eight-second period. The observer measures directed aperture crossings at every solver tick. Semantic steps use the same instances and their local passage functions. The token marks an observed outlet. Semantic step counts have no interpretation as elapsed seconds.

| Leaf IDs | Input and output | Memory, transition and limits |
|---|---|---|
| `funnel`, `B-bowl` | First drop, returning rail or carry → neck | No memory. [Rippling bowl](../m08/ripple.mjs) with a 0.22-cell aperture. A's return lip is a taller candidate at 4.65 cells. B's remains at 4.28. |
| `A`, `B` | Neck → left or right rail | One pose each. The next pose selects the matching exit. [Bit assembly](../m08/assembly.mjs) uses the same [M-08 joint and receivers](../m08/dynamics.mjs). Gravity, impact and the stops determine the physical pose. |
| `*-liftN` | Lower feed → upper tray | Continuous shaft phase. Each [M-09](../../../../../src/components/ferry.js) gains 60 mm. Each rotor's 184 local boxes contribute all their triangles to one moving collision mesh. Ramp and wheel materials are model estimates. |
| `*-seamN` | Upper tray → next wheel | Passive. The [tandem plate](../../../../shared-toggle/counter-second-ferry-wide/tandem.mjs) loses about 0.38 mm and shifts the next wheel laterally by 3.74 mm. This plate has no identified stock equivalent. |
| `*-bendN`, `low-lead` | Inlet → quarter turn | Passive level [T-04 model](../../../../../src/components/curve-track.js), with estimated radius. |
| `*-back` | Far turn → near turn | Passive [M-06 model](../../../../../src/components/ramp.js). Its length and descent close the route geometrically. |
| `*-return`, `low-cross` | Straight inlet → outlet | Passive [T-06/T-07 model](../../../../../src/components/straight-track.js). Continuous dimensions are estimates. |

One-Bit Loop has 22 leaf instances and 23 wires. Its left and right branches each use three lifts, two seams, three bends, a ramp and a straight. The counter has 44 leaf instances and 46 wires. The low branch adds a lead bend and a cross track. Each high branch uses five lifts with four seams. Each arm has its own return, so no additional merger is assumed. The named `left` and `right` paths refer to the last rocker in the carry chain. A single return feeds the next visit. No new drop or rocker initialization occurs between laps.

## Inspect the return

Both VTech views use the [same wheel and track shells](../appearance/return.mjs). Each blue wheel follows its own axle. The eight pockets and markings come from the [wheel model](../../../../../src/simulator/wheel-model.js) and [reference photographs](../../../../../references/vtech/images/SOURCES.md). Track colors and outlines follow the [XL100E inventory](../../../../../references/vtech/ultimate-xl100e-build.pdf#page=2). The lower motor cases were shortened to clear adjacent trays. Casework, slots and trim are visual estimates. **Colliders** shows the actual contact geometry, including continuous running beds and the provisional seams. **Disconnect** removes the long ramp on each branch from the assembly and all three renderings.

## Checks and evidence

[Booklet.loop_lap, loop_reuse, loop_cut and counter_lap](../audit/Boards.lean) cover ideal wiring. [The test](test.mjs) compares each observed lever outlet and complete retained store against the direct UMC execution, then every semantic leaf crossing against the solver's measured crossing sequence. The port audit follows every rocker arm through stateless components to the next rocker, compares the projected wires with UMC and rejects all 69 disconnected variants. The direct circuits have no MarbleC or Marbly program. The analog model has finite experimental coverage only.

| Check | One-Bit Loop | Two-bit counter |
|---|---|---|
| UMC ↔ semantic, 12 laps per legal input | [24/24, 23 single-wire cuts failed](receipts/semantic.jsonl) | [48/48, 46 single-wire cuts failed](receipts/counter-semantic.jsonl) |
| Geometry screen | [18/24 worlds, six escapes at the original lip](receipts/grid.jsonl) | [27/27 worlds](receipts/counter-grid.jsonl) |
| Held-out starts, phases, resolution and longer runs | [36/36 complete laps in eight worlds](receipts/validation.jsonl) | [44/44 in seven worlds](receipts/counter-validation.jsonl) |
| Physical removals | [19 escapes, four timeouts](receipts/physical-cuts.jsonl) | [33 escapes, ten timeouts](receipts/counter-physical-cuts.jsonl) |

The 4.28-cell inlet on One-Bit Loop let both branches overshoot the funnel across all three bend radii. Every tested combination in the taller 3 × 3 region completed two consecutive laps per pose. Validation uses the center. For example, at 960 Hz Loop from 1 returned at 17.115, 35.163, 52.163 and 70.059 seconds with observed poses 0, 1, 0 and 1. Counter from 01 returned at 31.180, 51.870, 82.334 and 102.626 seconds with 10, 11, 00 and 01. The [neck overlap experiment](receipts/neck-overlap.jsonl) explains why rest must be measured before the next impact. The original failure remains recorded.

Each physical removal takes away collision geometry and the associated wires. Several seams serve two adjacent wires. A seam removal stranded the ball through the timeout, while cutting the back ramp caused an escape. Removing one topological wire alone cannot move a physical body. These controls establish the effects of the listed interventions on tested trajectories.

**Stock construction remains open.** A [triangle intersection screen](receipts/clearance.jsonl) finds four inter-part surface intersections on One-Bit Loop and ten on the counter at the initial poses, all between adjacent parts. In particular, the M-09 tray walls extend into the next bend. The counter also has intersections at A's carry rail and B's bowl, and at the low lead into its first lift. Fixed Rapier colliders can intersect. Physical plastic needs a measured mating design. Check housing thickness and swept volumes, support seats and loading, actual track lengths and joint offsets, lift pitch and discharge spread, seam compatibility, M-08 funnel profile and hinge response, marble size, friction and readiness across independent rebuilds. The simulation fixes passive parts in space. No measured supports, stock bill of materials or child-build claim follows.

From the repository root with the locked dependencies installed, run

```sh
node research/vtech/lab/booklet/loop/test-simple.mjs | cmp - research/vtech/lab/booklet/loop/simple.jsonl
node research/vtech/lab/booklet/loop/test.mjs --quick
node research/vtech/lab/booklet/loop/test.mjs
node research/vtech/lab/booklet/loop/test.mjs --replay
node research/vtech/lab/booklet/loop/clearance.mjs
node research/vtech/lab/booklet/m08/test-assembly.mjs
```

The first command reruns all semantic cases and checks the recorded physical rows. The default also reruns each path and the cut-return controls in Rapier. The full replay recomputes every grid, validation and removal row and compares with the raw receipts. For parallel replay, use one process per zero-based shard, e.g. `--replay --shard 0/5` through `--shard 4/5`. Positions are metres and velocities are metres per second. Solver ticks use 960 Hz unless a row specifies another rate. Entry offsets, bend radii and lip elevations are in 60 mm cells.
