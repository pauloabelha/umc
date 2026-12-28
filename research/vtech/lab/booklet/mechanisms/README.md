# Merge, barrel and separator

The three isolated lessons refine named devices in the [course room](../../../papers/umc-course/engine/room-topology.mjs).
The same [local rules](contracts.mjs) are used by [room execution](../audit/leaf-net.mjs).
**B** is the normal resident marble (cyan, 2 g here). **C** is the control marble
(orange, 4 g metal here). These are experimental mass assignments. The course's
device IDs `B` (barrel) and `C` (phase lever) are distinct from the marble labels.
The [Lean development](../../../../shared-toggle/universality/OneBarrel.lean) treats the
rendezvous and separation rules as hypotheses.

## What the wiring does

| Device and public ports | Child sequence | Retained state and next admission |
| --- | --- | --- |
| `merge0.left` or `.right` to `.out` | The selected T-08 approach delivers one marble to the corresponding side of the M-03 bowl. Both sides lead to its bottom aperture. | No memory. Allow the next input after the previous marble crosses downward. Material survives. Inlet identity is lost unless carried separately. |
| `B.in` to `B.out` | The M-18 tray retains the first marble. The second different marble enables discharge onto the T-08 receiver. | Empty, holding B or holding C. The physics model also retains hinge pose, velocity and the actual marble state. Check both receiver crossings and rearm before the next pair. |
| `X.in` to `.helper` or `.control` | The M-56 strip releases B to the T-17 lower catch, or carries C to the B-01 straight receiver. Each receiver has its own measured exit plane. | No stored bit. The isolated lesson admits the next marble after the first observed terminal crossing. The full room also needs overlapping arrivals. |

[The assembly](assembly.mjs) names every child and socket, including the handoffs
where the marble travels freely under gravity. The semantic cursor advances one
leaf at a time. The [physics adapters](physical.mjs) read actual motion and reject
mismatched collider inventories. Geometry comes directly from the [merge](../merge/dynamics.mjs),
[tray](../m18/dynamics.mjs) and [separator](../../m56/physics.mjs) collision descriptions.
Both views draw those same leaves. The semantic marker labels the active component,
without implying a continuous trajectory. The cube view samples triangles in each
body frame and carries the tray shell through the actual rigid transform.
No ornamental supports are added. The M-56 lab's test floor lies outside the
component inventory and is omitted from the drawing. No stock snap or support
assembly has been established.

## Inspect a part

**Parts** is the default view. Select **Colliders** to see the actual contact
surfaces or **Cubes** to sample them. Select the same button again to return
to the molded shell. Every view uses the same part IDs and poses. A switch
of appearance never advances the simulation.

The [shells](skins.mjs) use the [lab plastic finish](../appearance/plastic.mjs).
The octagonal M-03 rim and two slotted red T-08 ramps follow the
[5036 guide, PDF page 2](../../../../../references/vtech/5036_FR_Adventure-Set-S100_Guide-de-Construction.pdf#page=2).
The ramp colliders have a continuous bed. The [5194 inventory](../../part-sprites/SOURCES.md)
shows the green M-18 scoop and yellow pivot. Only the scoop follows the
rigid body's rotation. The yellow hinge cheeks are an estimate at its fixed
axis. The [M-56 shell builder](../../m56/part-appearance.mjs) draws the
existing strip, ribs, end clips and two receiver profiles from the [5716
candidate](../../m56/README.md). The fixture's support towers and test bench
are outside the lesson. Slots, rolled edges and clips are visual details.
The lab tests leave their stock dimensions and contact behavior open.

## Evidence and repeatability

Read [the fixed protocol](PROTOCOL.md) and [raw records](receipt.jsonl).
The isolated serial sample gave 8/8 merge exits, 4/4 complete mixed barrel pairs
and 64/64 separator exits in 16 four-marble streams. Each of the five internal
handoff deletions interrupted semantic execution. Removing the corresponding
physical rail or receiver prevented completion in all five tests. Turning the
field off sent C through the B outlet. The barrel uses the [broad outlet candidate](../m18/README.md)
selected in a separate receiver study. They do not supersede [broader failures](../receipts/README.md).

| Remaining problem | Required measurement |
| --- | --- |
| Merge downstream extension | The [5036 guide model](../../m03-t10-model.mjs) has no qualified T-10 capture. Measure opposing approach sockets, bowl profile, neck separation, receiver orientation and spiral clearances. |
| Barrel rearming | The [5296 reference](../../m56/catalog.mjs) does not fix the tray balance. Measure profile, empty mass and inertia, center of mass, hinge drag and limits, and both loaded states. |
| Magnetic handoff | The [5716 source and prior grid](../../m56/README.md) do not give the field map or feeder. Measure magnetic response, clips, launch position, velocity and spin, and the matching receiver apertures. [Arrival timing](../barrel-sorter-admission.md) and [lateral spread](../barrel-sorter-lateral-envelope.md) both caused failures. |

Direct navigation can begin preparing a new world before the default
lesson finishes loading. Concurrent WASM initialization invalidated live
Rapier handles. [Initialization](rapier.mjs) is now shared across the
booklet. The [overlap test](test-init.mjs) disposes the superseded world
before admitting marbles to the remaining fixtures.

From the repository root, with locked dependencies, run

```sh
node research/vtech/lab/booklet/mechanisms/test-init.mjs
node research/vtech/lab/booklet/mechanisms/test.mjs > /tmp/hand-offs.jsonl
cmp /tmp/hand-offs.jsonl research/vtech/lab/booklet/mechanisms/receipt.jsonl
npm run build
python3 -m http.server 5210 --directory dist
# In another terminal with the same working directory
CHROME_BIN=/path/to/chromium node research/vtech/lab/booklet/test-physics-window.mjs
UMC_URL=http://127.0.0.1:5210 CHROME_BIN=/path/to/chromium node research/vtech/lab/booklet/mechanisms/test-skins-browser.mjs
```
