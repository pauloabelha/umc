# L0 static VTech fit — do not skip layers

A picture of all model leaves is not an assembly. Rigid-body simulation is
optional for the static viewer; physical geometry and wiring are not.

## Qualification chain
1. **L2** immutable shared-switch graph. **Closed** for the Marbly-8
   named graph and uniform instruction proof.
2. **L1** actual seven-site room event model. **Closed conditionally**:
   stock part contracts are premises, not observations.
3. **L0-centreline** verified constructive routing, including explicit
   fan-in merges, powered ascents, descending ramps and port endpoints.
   **Closed mathematically in the stated centreline model**, not finite
   stock geometry. Marbly-8 has 150,272 point-to-point connections,
   37,567 passive mergers, and extent 1,502,728 × 2,624,877 × 601,089
   cells. The route is deliberately not optimized for toy-scale fit.
4. **L0-stock** not closed. A stock assembly manifest must enumerate each
   actual leaf transport/control part, give source dimensions and facing
   ports, support/occupancy, and match every boundary connection to the
   L1 topology and every ascent to a declared lift mechanism. In
   particular, M-09 Ferris-wheel lift is documented in the archived
   Ultimate XL100E build guide, p.2, 2-2 and 3-21; no qualified repeated
   handoff, stock rise, or elevator count for this circuit is known.
   The green single-entrance lever has no confirmed stock part number.
5. **VTech sprites** render only a static placement manifest once it
   exists; semantic events are sufficient to animate it. Unknown parts
   and branches may be shown as explicit unqualified proposals, never
   presented as fitted stock.

The printable/machine-readable inventory gate is `vtech-geom-gate.mjs`.
It deliberately exports null counts for fitted stock pieces and lifts.
Use `node research/vtech/lab/test-vtech-geom-gate.mjs`.

Next engineering work: reusable source-anchored room footprint plus lift
handoff template, validate all ports and support, then use the existing
packed/reused lane routing to reduce the size. Do not attempt to certify
the full CPU by painting over unqualified modules. Preserve Gate 1A.

## Connected room dual representation

`room-topology.mjs` maps the actual native room transition relation into
15 directed logical paths, elaborating the B/D fan-in into five explicit
passive mergers and 20 transport connections. Every native transition
is checked against its corresponding path through these mergers:
192 reachable local states, 324 scheduler transitions.
`crystal-room-view.mjs` renders the same placement as colored blocks
or static stock-reference sprites. The M-18, M-09, track and base images
are clipped from archived manufacturer inventories; unidentified levers,
M-56 and merge forms are explicitly unqualified proxies.
Each transport run includes a powered ascent; the wheel sprite identifies
the candidate stock mechanism, not the unknown count of actual wheels.
This is the connected local-room placement candidate, not a fitted CPU.

## Whole-machine hierarchical candidate
`hierarchical-vtech-layout.mjs` places all 37,568 instances of the
same connected seven-site room. Each room has five separate external
boundary sockets. All local routes lie on negative-z lanes inside
that room's own disjoint x interval; global routes use positive-z lanes
and the translated external sockets. The boundary adapters are
explicit unresolved port-fitting obligations, not hidden shares.
It includes **262,976 native sites, 187,840 internal passive mergers,
751,360 internal transport runs, 37,567 external mergers and
150,272 global transport runs**, hence 901,632 conditional powered
ascents. A stock-wheel count is still undefined. All 112,704 original
wire destinations are rechecked after translating the global port
locations. This is a parametric integer-centreline candidate with
tested topology; no claim of practical size, finite clearance or fit.

## Orbitable 3D room viewer
`crystal-room-3d.mjs` projects the same conditional room manifest from an
orbitable 3D camera; it does not call a physics evaluator or alter native
state. It reuses repository M09 FerryElevator, T-gate and merge model-body
descriptors plus M18/M56 source-profile approximations. Transport
envelopes follow the actual directed route segments; they are not stock
part counts or qualified supports. Drag, two-finger pinch, +/- and Focus
work without WebGL (software projection of 3D geometry). Cubes and
static models preserve camera and the native contact cursor. The 2D
reference-sprite version is still available.

## Single-source sparse occupancy
The 3D room renderer no longer constructs independent cubes. Its source
geometry records have stable leaf/run IDs and complete oriented-box faces
from the static models. `voxel-projector.mjs` computes sparse unit
occupancy by OBB intersection; air has no record. Long rotated solids
are subdivided only for candidate enumeration, tested against the same
geometric union. Both model and voxel modes use the same geometry records,
state-dependent lever pose and camera; the top projection is also of
those same solids. Greedy faces at distance preserve the occupied-voxel
surface; when zoomed individual exposed cell faces show the integer
grid. The halo follows the actual observed control/helper role. Counts are unique occupied cells of approximate model geometry. Cells shared by multiple model owners are retained once with all owners and marked rose; the conservative voxel overlap is not a stock collision verdict or clearance certificate. No invisible support or filler cubes.

## Model mouth joins and pick-to-focus
`vtech-port-adapters.mjs` distinguishes model mouths from abstract datum
sockets. `roomGeometryManifest` obtains actual declared TGate/MergeTrack/
FerryElevator ports transformed in the **same frame as their mesh** and
uses the prior M18 scoop/M56 strip-and-catch approximations for unresolved
mouths. It adds explicit candidate adapter segments and places the
M09 model by its inlet, joins its outlet to the remaining conditional
ascent, and checks continuity across all 40 endpoint joins and 20
wheel chains. Increases in height are tagged as powered, not passive.
This proposal does NOT establish finite clearance, support, compatible
stock adapters, lift capacity or physical operation; it changes only local
display geometry and must not be mistaken for the prior global
centreline proof. All voxels are derived from the new actual model solids
and proposed adapter geometry; overlap cells are surfaced instead of
silently repaired.

Tap-to-focus uses projected visible faces and their actual part owner
IDs; the camera targets the corresponding model box, not an unrelated
logical coordinate. It does not execute a semantic step. Both display
modes preserve that owner and camera.

The independent small positive reference is
`modeled-counter-manifest.mjs`, which extracts the existing
`makeCounterFixture` Circuit (19 components, 21 exact port-frame
connections, four actual modeled FerryElevator instances, 66 transformed
bodies) without running physics. The existing modeled dynamics receipts
show four eight-lap successes and four cut failures; this is not
manufacturer stock qualification. Its geometry includes trimesh shapes,
which the current box-based voxel renderer must not pretend to support.

## Follow camera and discrete lift stacks

The Follow marble control observes the current control position, not the last
inspected room or an idle helper event. In the room view it uses the native
contact clock at 10 contacts/s initially, with the same center in model and
voxel styles. A part selection or Overview releases follow mode. Camera
motion never changes the interpreter or its state. At fast playback only
the most recent displayed boundary is rendered; this is not continuous
physics.

An unbuilt powered ascent no longer creates a solid shaft or occupied
voxel. It is a dashed plan annotation. A modeled M09 at the foot does not
realize the remainder of that ascent. The 1–4 stage lift reference is
extracted from the actual port-mated four-lift counter fixture; each stage
is a separate modeled FerryElevator and each intermediate transfer is an
existing passive seam. For n stages the modeled total gain is n lattice
levels (0.06 m per stage in the source estimate), less explicit seam loss.
This is a separate reference, not a fitted replacement for the CPU's
unbuilt lift paths. Stock dimensions, stacking support, swept clearance
and full layout remain open. No new physics qualification is claimed.

All provisional transport segments (not just powered ascents) are now
excluded from the room solid/voxel manifest. Optional dashed routing is
off by default and cannot affect geometry IDs, voxel occupancy or picking.
The room is explicitly an **unplaced model inventory**, not an assembled
stock circuit. Its layout fits the component models rather than the
discarded long transport envelopes. The separate lift-stack reference
retains the exact existing modeled fixture joins.
