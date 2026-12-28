# One powered wheel, one Bit

The earlier installation provided three lifts on each arm. With one sphere in flight the two paths are mutually exclusive. A level join can feed a single lift. The join discards the path only after A has stored the new bit. A lap is a downward crossing of the funnel neck after the A outlet and every shared part in order. At each rail departure and just before each neck admission the stop angle must be within 0.03 rad and angular speed below 0.15 rad/s, as in the [original measurements](../loop/index.mjs). Allow 30 simulated seconds from launch or from the preceding lap. Use constant shaft speed throughout. Never intervene on the sphere, stop or gate after release.

## Design constraints

Treat one unit of the [existing M-08 model](../m08/assembly.mjs) as a provisional cube pitch of 60 mm. The two rails extend 219.6 mm across, so fitting them in four cubes requires at least 54.9 mm. This assumption does not measure the real kit. Keep the existing M-08, 21.6 mm sphere, Earth's gravity and passive hinge unchanged. Use 2 g for B and 4 g for C, contact friction 0.15 on the marble, 0.18 on return rails, intake and rotor, 0.20 on the rocker, 0.23 in the bowl and rocker rails, 0.25 on the wheel retainer and catch, and zero restitution. Test sensitivity below. The 21.6 mm diameter gives a displaced volume of 5.28 cm³. Trial densities are 0.379 and 0.758 g/cm³, consistent with hollow shells. The contact model uses solid sphere inertia. The gravity world uses 960 steps/s and 12 solver iterations.

The A outlets are y = 119.4 mm. Return to its inlet bowl at 239.4 mm. The bowl plus rocker and rails consume exactly two pitches, of which the neck-to-outlet displacement is 93.6 mm. The return includes a [wheel](wheel-protocol.md) rising three pitches. One discrete ramp loses one pitch. The [T-08](drops.mjs) crosses one free cell and descends one level. Its theoretical reservation is 1 × 1 × 2 in width × depth × height, counting both socket levels. See the [5423 guide](../../../../../references/vtech/ultimate-xl100e-build.pdf), step 3-2, and the [5194 guide](../../../../../references/vtech/super-action-5194-build.pdf), steps 1-2 and 2-7. The four T-07 straights each run two cells. The final T-06 runs one. The solver uses a 60 mm clear lane plus two 5 mm walls. These overhang the nominal lane, so the reservation alone cannot establish fit. The level merge includes 1.2 mm of registration correction at its upstream boundary so the existing M-08 outlet at z = 121.2 mm leads to the wheel at z = 360 mm after four nominal spans. All subsequent lengths use whole pitch multiples.

The Y is an experimental two-inlet guide, with converging cheeks and a common outlet. No stock part identification is claimed. M-03 alone has a vertical drop in its model, so it cannot be substituted at this height. Without a retaining rim, both starting bits sent a 2 g sphere over the shallow funnel after a two-pitch ramp. A one-pitch ramp also lost the sphere. A fixed 40 mm lip around the bowl except at its inlet retained both starts for four laps on the first pilot. A separate trial with 4 g also completed four laps. A static screen of the first pilot found two adjacent interferences between the tilted lift walls and the first bend. The final lift clips these two walls at the discharge face.

## Screen and validation

Screen Y exit half-widths 15, 18 and 21 mm at retaining heights 30, 40 and 50 mm. These leave at least 4.2 mm transverse freedom per side around a centered sphere and keep the walls in the 60 mm pitch. For both starting bits require two laps with B. Keep the central pair if it belongs to a contiguous passing rectangle extending in both dimensions. Keep failed trajectories. Recheck the bare rim and the untrimmed pilot separately. A successful run must preserve every component ID, exit and settled pose in the semantic trace.

Hold the geometry fixed for validation. Exercise both materials and both starts. Keep consecutive admissions in the same world. Vary rotor phase, transverse release, time step, mass and sliding friction separately from the design screen. Include at least one longer run and report all outcomes. Remove each indispensable link in the semantic network. Remove each traversed return part or corresponding contact surface from the physics world in turn. Interventions have no effect on the simulation clock. Review support assumptions and shape intersections independently.

Freeze the 18 mm half width and 40 mm lip. For each starting bit and each mass run eight undisturbed laps. Repeat four laps with (+1.5, −1.5) mm launch offset, phase 0.27 s, 900 Hz, track/ball coefficients 0.13/0.10 and four with (−1.5, +1.5) mm, phase 0.68 s, 1080 Hz and 0.25/0.22. Compare these 64 held-out laps to UMC at each completed neck crossing. Record hangs and escapes. Remove each of the 13 trajectory components in a fresh run. Recheck the omission of just the bowl rim for both starts.

## Results for the mounted assembly

| Intervention | Observed result |
| --- | --- |
| 3 × 3 screen, both starts | All 18 worlds completed both laps. The center survives all eight neighboring settings. |
| Fixed geometry, two masses and both starts | 32/32 nominal laps and 32/32 perturbed laps. All admissions found the rocker ready. |
| Cut each semantic wire, choosing a start that takes that wire | Each of 14 runs stopped at the disconnected outlet. |
| Remove one traversed part at a time, then omit the rim for each start | 13 escapes and 2 timeouts. Removing the T-06 or the funnel timed out. No run completed a lap. |
| Examine initial contact meshes for inter-part triangle penetration | Two witnesses without the outlet trim. Zero with it. |
| Delete each colored cube from the mount manifest | All 38 incomplete stacks were rejected. |

The 64 validation laps ranged from 17.290 to 22.965 simulated seconds, median 21.065. Measure from release to the first completed neck return, then from neck to neck. Each event records the simulation tick, actual exit, velocity, sphere position, shaft angle of the rocker, spin and bit. A neck event also records its earlier admission sample. The rocker can already be moving by the time the sphere crosses the lower neck plane. The final snapshot can follow the last measured tick by up to 15 solver steps. Runs that reach the requested count while still running are successful and could continue with the same world.

[Mounts](mounts.mjs) place 38 colored cube colliders in 14 columns above a datum at y = 54.4 mm. Eight custom seats couple the plates, guide, funnel and drive to their footings. No seat spans a complete level. Each transport component touches a mounting face. Every cube and seat touches a solid above and either the datum or another solid below. The last T-06 bears on only 30 × 5 mm along its edge. Centering that stack would pierce the existing right rail. The fixed supports model contact obstacles. Stability, clips, load paths, housing clearance and the strength of this offset footing remain untested.

**Physical qualification remains open.** Measure the real cube pitch and socket offsets, the rocker and bowl, the rotor, launch speed and torque under load, marble diameter and masses, and contact and rolling losses. Identify stock equivalents for the level collector, guarded intake and mounting seats or test them explicitly as custom parts. The wheel is an enlarged candidate. Its independent [lift trials](wheel-protocol.md) quantify capture and clearance under the model assumptions. The simulation has no measured rolling resistance, drive stall or support deflection.

## Reproduction

From this directory with the repository dependencies installed and Node 24, run

```sh
node verify.mjs --quick
node verify.mjs
node verify.mjs --replay
node trial.mjs '{"bit":1,"material":"C","laps":8}'
```

The quick check matches the archived contacts to the executable component graph and direct UMC lesson, tests every wire cut and checks geometry and supports. The default also reruns the two central screen trials. Full replay compares every value of all 45 [raw JSON Lines records](receipts.jsonl.gz) in screen, validation, removal order. The [historical pilot log](pilots.jsonl.gz) preserves six failed unguarded attempts, three early guarded runs and two runs after trimming the discharge. Those prototypes predate the final mounts and used different construction defaults. Only the final archive is a replay target.
