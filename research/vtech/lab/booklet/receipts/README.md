# Physical experiments, 28 December

This chronological log describes successive previews. For the current assembly, read the [booklet evidence](../README.md) and [return experiments](../loop/README.md).

No stock qualification or new formal theorem. All dimensions and inferred internal geometry are candidate parameters. The displayed preview uses the two-rocker candidate without the later funnel neck search; it passed 171 of 177 executed repeated drops in a planned 192-drop screen (6 failures truncated the remaining sequences). The browser completed four successive drops in each operation at 390 and 1440 pixels. The single-bit regression remained 180/180. The two physical rockers instantiate the very same `installRocker` function. One marble is admitted once and crosses the physical outlet of A into the gravity-fed inlet of B without software repositioning. The terminal detector reads the actual outlet and both angles; it does not select a route.

M-18: initial grid 243 trials of parameter combinations, 3 pass both arrival orders at the discharge envelope (no receiver). The 243-point secondary grid passes none. The selected model adds a real passive receiver collider. 60/66 attempted pairs across offsets and gaps passed, 6 failures curtailed the planned 90-pair screen. Both orders pass two successive pairs in the mobile browser. The marble feed is manual at a provisional inlet, the effective center of mass and relative marble masses are unmeasured. The interface is specifically a mixed ordinary/metal pair, not a guarantee for two arbitrary balls. The same board retains the tray state between cycles. No rail/port fit, stock calibration, or shared-room continuous refinement claim.

The later funnel-neck sweep, and independent validation, are separate from the preview; do not conflate selection runs with holdout results. Loop/return lift, merge, shared bit, and DECJZ still require full actual stock-shaped continuous assemblies. Existing M-56 mixed sorter candidate is a separate independent model.

Second INC/DEC preview: source-derived funnel candidate adds a short vertical neck of 0.1 cell; the neck is a mechanical hypothesis, not measured M-08 CAD. 12/18 neck configurations each passed 48 sequential exploratory drops. The frozen selected center (rise 2.15, forward 2.6, rim 1, hole .22, top 4.28, bottom 3.65, neck .1) then passed **400/400** independent holdout drops: both instructions × four starting words × five offset pairs (0,0; ±.04,∓.015; ±.015,±.04), ten successive marbles in every retained world. Same continuous marble, correct observed terminal and word, no resets. Browser 390/1440 each passed four repeated drops for INC and DEC. Ordinary semantic INC/DEC now support external re-admission: 800 completed iterations, 1,200 crossings, independent ideal/native checks. No actual stock geometry calibration. Later M18 receiver grid 1/81 six-case passes; refined 68/73 pairs; smoothing the tray surfaces eliminates one reproducible jam but retains other single-marble discharge failures (80/85 attempted pairs). Keep the existing barrel candidate in preview, not claim solved. Next work: M03/T10 merge, robust barrel release and readiness, M56 full inlet capture and repeated sorting, then actual shared-bit protocol and DECJZ. Do not synthesize stock lift or change physical state from semantic output.

## Merge boundary
Reused the existing source-anchored M03/T10 component definitions, not a synthetic Y junction. Full M03→T10 screen: 243 parameter combinations, both inlet captures seen for all 243, 0 combinations fully passed both terminal outputs (66 single-side successes of 486). Removing the downstream T10 as a diagnostic isolates the M03 downward aperture. Frozen M03 candidate with two modeled rails: **150/150** consecutive alternating external drops (5 lateral offsets × 3 release positions × 10 repeated drops per world), real common downward exit plane, negative vertical velocity; output position, velocity and spin logged. This is only the merge's vertical port, not the complete connected T10 transport or stock geometry. The booklet physics view renders the same actual collision shapes and exposes the boundary; downstream stock connection remains open. The next experiment must use these observed exit envelopes against the actual T10 input; do not claim full merge-and-transport solved.

## M03 → T10 receiver isolation (03:03 Rio)
`node research/vtech/lab/booklet/merge/test-receiver.mjs` replays all 150 previously observed M03 mouth states (position, linear velocity, angular velocity) into the unchanged approximate T10 inlet geometry, using three downstream displacements and both existing collision representations. Each of the 900 diagnostic trials uses a fresh isolated receiver; this is not a continuous two-part trial. Actual terminal crossing is required. No parameter is fitted to the correct semantic output.

| Downstream displacement (m) | Segmented collision boxes | Continuous surface |
|---|---:|---:|
| −0.025 | 40/150 | 0/150 |
| −0.035 | 55/150 | 20/150 |
| −0.045 | 40/150 | 25/150 |

180/900 reach the terminal; 515 escape and 205 time out. 65 of the 150 inlet states fail in every tested setup. 895/900 contact the receiver at least once, so simply making contact is not an adequate port contract. The best sampled geometry passes only 55/150, not close to the 150/150 isolated M03 boundary. We need the real T10 inlet capture surface, orientation, neck-to-receiver separation and clearances from physical measurement (or adequately detailed source CAD), and a new full coupled replay. No invented catch funnel or automatic repositioning. No UI or stock qualification change.

## M18 passive dwell / rearm screen (04:00 Rio)

The M18 smooth-tray candidate previously passed 80 of 85 attempted pair releases. The five failures motivate a passive mechanical question: can the tray stay tipped until the second marble leaves, while still retaining the first arrival and returning empty? With gravity alone, raising the fixed counterweight toward pivot height reduces restoring torque near the tipped stop; increased angular damping changes the transient. Neither adjustment is a sensed or commanded latch. Both parameters are unmeasured.

`node research/vtech/lab/booklet/m18/test-passive-rearm.mjs` and the same command with `dwell` use the identical tray profile and receiver, two arrival orders, prior failing sequences plus two control sequences. First marble must be observed within the rest-tray bounding envelope, with near-zero angle and angular speed; both marbles must cross the genuine receiver exit and the tray must be ready by the three-second deadline. This envelope is a diagnostic necessary check, not an exact contact or invariant proof. Raw records include first/second observed exit ticks, tilt extremum and the retained object's position on failure. No reinsertions, no motor, no state-dependent forces, no tray reset; completed marbles removed only beyond the terminal.

| Search | Parameter pairs | Planned pairs | Attempted | Passed | First-retention failures | Release failures after first retention |
|---|---:|---:|---:|---:|---:|---:|
| Prior COM neighborhood | 9 | 315 | 216 | 181 | 14 | 21 |
| Reduced restoring torque, near-pivot COM | 9 | 315 | 168 | 127 | 36 | 5 |

No configuration passed all seven five-pair sequences. Early failures truncate that sequence; unexecuted planned pairs are not counted as successful or failed. Best by completed planned pairs is damping .2, balanceY −.36 (26/29 attempted, 26/35 planned). The closest-to-pivot search trades release failures for first-retention failures; it does not make the component reusable. We do not activate a new candidate, and no holdout is admitted. A stronger physical model requires measured empty-tray mass/inertia/COM, pivot friction, actual wall shape and tipping/return stops, plus measured individual loaded states and both marble masses. No additional arbitrary geometry is justified on these data. Previous candidate and its exact limitations remain visible.

## M56 actual-force upstream boundary (05:00 Rio)

Frozen existing M56/B01 model and T17 catch, field 9 and sigma .30, no geometry or force-law change. The test fixture initializes an incoming marble once *before* the first dynamics step (not a documented stock feeder). Positive normal speed means moving toward the underside. Input distances are in model cells; velocities are m/s. Actual outlet crossings are compared with the independent material contract. First nonpositive Rapier contact-distance manifold is logged separately from predicted contacts; recomputation with corrected observer produced identical trajectories and output results for all 324 cases.

`node research/vtech/lab/m56/test-entry-envelope.mjs`: 324 inputs (three along-strip positions from −.20 to +.04, three normal gaps .05/.10/.20, normal velocity −.15/0/+.15, two tangent speeds and three lateral offsets, both materials). Ordinary 149/162, metal 75/162; 53 metal wrongly take the near outlet, 34 have no crossing. At position −.20, only 2/54 metal trials succeed. At −.08 with +.15 normal velocity, all 36 trials across gaps, speeds, offsets and materials succeed. Merely aiming forward along the strip is not a general capture contract.

A new local grid (`--local`, all values disjoint from the broad grid) near that upstream slice: **216/216** correct, 108 per material, over position [−.10, −.06], gap [.07,.19], normal speed [.12,.18], tangent [.30,.40] and offsets ±.04. This is an observed discrete neighborhood only, not a continuous tolerance proof or a qualified stock feeder.

`node research/vtech/lab/m56/test-upstream-stream.mjs`: 12 independent fixed-seed streams of 20 requests in a continuous world, spacings .5/.8/1.1 s, independently sampled states inside the local ranges. 240 accepted, 235 correct, 7/12 complete sequences. No reset or automatic retry. All five failed marbles are metal, all reach the far strip envelope but fail the receiver crossing. Replaying the five exact incoming states alone (`test-upstream-failure-replay.mjs`) reproduces all five failures with far-strip envelope reached. Thus this evidence locates the residual bug in individual upper-receiver handoff, not necessarily stream interference.

The stronger boundary result should guide a real feeder design once the stock M56 inlet shape, clips, field map and B01 mating geometry are measured. It does not establish that a stock feeder provides these normal approach velocities, or solve the B01 receiver. Existing booklet visualization, previous grid failures and physical status remain unchanged. No software steering, no new components or hidden resets.

## Shared bit: physical composition gate (06:05 Rio)

The inventory is derived directly from the canonical course room topology, not a diagram supplied by the renderer. Its seven core sites are three levers (candidate M-08), one barrel (candidate M-18) and three material sorters (candidate M-56). Elaborating fan-in gives five two-input mergers and 20 distinct internal transport connections including inlet-to-core paths. Their geometric placement remains unqualified.

`node research/vtech/lab/booklet/test-shared-room-physical-gate.mjs` exhausts distinct enabled local semantic event histories from each fully ready start (both physical pose bits and both public entries), and continues the actual helper contacts after the normal marble exits until the helper returns to its barrel. Single bit D flips exactly once. Branch: one history per pose, two contacts to readiness, four mandatory connection segments. Blind: 90 distinct histories per pose, 12 contacts to readiness, 15 mandatory connection segments; first exit may leave 0, 1 or 2 pending helper contacts. Both entry paths are included explicitly from the source inlet chains, because roomStart begins at the first visitor's destination. All 20 source connection segments appear across the four cases. This is finite executable inspection of the existing conditional semantic contract, not a new physical or Lean proof.

The booklet Physics tab for Shared bit now states the exact composition gap and gives a compact navigable parts inventory plus a link to the fixed native wiring. It does not show a fake connected scene. Browser checks at 390 and 1440 pixels verify inventory, actual native wiring mode, navigation to the working isolated Merge model, and no page errors. Since the required merge, barrel and magnetic sorter still have observed model failures and transport port fits/lifts are unmeasured, the full continuous shared switch remains blocked. No mechanical state is assigned from semantics.

## Two-bit direct DECJZ (07:00 Rio)

The direct course wire table, not the compiled CPU or the separate six-switch
shared INC/DECJZ board, is authoritative. There are two shared bits, each
with its own data lever and control/helper state. The inventory is 6 rocker
candidates, 2 barrels, 6 sorters and 10 elaborated merges; 40 room-local
connection segments including local inlet/outlet paths, plus six board wires
(three inter-room connections and three terminal connections, two of which
lead to the same DECREMENTED terminal). These are logical connection counts,
not a physical parts list for fitted tracks, supports or lifts.

The public trace is:

| Initial pose word | After each data flip | Exit |
|---|---|---|
| 00 | 01, 11, 10, 00 | ZERO |
| 01 | 00 | DECREMENTED |
| 10 | 11, 01 | DECREMENTED |
| 11 | 10 | DECREMENTED |

The first two flips of the zero case are Branch, the next two Blind.
The new admission method changes only the semantic external control cursor
after a recognized terminal. It never touches bits, helper stages, pending
set, contact counters or subsequent wiring. The next run uses the existing
native scheduler and exact debt accounting; this is not a physical marble
return or rearm mechanism.

`node research/vtech/lab/booklet/test-decjz-reuse.mjs` checks eight sequential
requests from each initial word over 9 scheduling-policy pairs and 20 seeds
per pair: 5,760 completed requests, 20,160 actual UMC crossings, 132,901
executed native contacts, cumulative base cost 133,920, final outstanding
debt 1,019 summed across retained streams, maximum per-boundary debt 4.
It compares the independent ideal and native crossing at every step, verifies
every resulting pose and exit, verifies the precise per-request base cost,
and compares the entire snapshot before and after admission except the
external cursor. All six board-wire deletion mutants fail at least one of
the four inputs. The four trace rows and failure witnesses are in
`receipts/decjz-reuse.json`. This finite replay is not a new universal
schedule theorem. Existing model suite 252 cases also passes.

The browser now exposes both ZERO and DECREMENTED, supports repeated
semantic passages and offers the actual component dependency inventory in
the physics tab instead of a fake physical assembly. 390/1440 browser
checks execute five passages from 11, then inspect the exact component
inventory; the shared-bit navigation regression also passes. Complete
continuous physical DECJZ remains open at the shared bit, transport and
stock capture contracts. No hidden reset or simulated path is presented as
rigid-body physics.

## Barrel → first sorter boundary audit (07:20 Rio)

The source shared-bit room connects `B.out → X.in`. Earlier M56 streams
inject marbles at 0.5, 0.8 or 1.1 seconds. The successful M18 receiver
crossings occur much closer together. `m18/audit-sorter-gap.mjs` reads
all previous successful mixed-pair records, preserves the failed-attempt
denominators, and computes actual exit gaps at 960 Hz:

| Existing barrel run | Successful / attempted | Median gap (s) | Gaps below 0.5 s |
|---|---:|---:|---:|
| Smooth tray | 80/85 | 0.08385 | 76/80 |
| Passive rearm screen | 181/216 | 0.10000 | 180/181 |
| Dwell screen | 127/168 | 0.12813 | 127/127 |

Both material orders occur; dwell includes one simultaneous-tick crossing.
The exact observations are at the barrel receiver outlet, not at the
sorter inlet. A connecting track could widen or narrow gaps. No measured
route, exit velocity/spin states, or sorter capture inclusion are available
yet. The next independent test should record complete exit states at that
plane, then compare matched solo and same-world pair arrivals at a named
sorter injection plane with explicit gap sensitivity. It must not assert
that synthetic injections are a connected VTech assembly.
