# A powered three-level return

Hypothesis. Model one M-09 with the inlet and outlet on opposite faces, one wheel restoring three cube levels. The [5423 guide](https://www.vtechtoys.com/assets/images/default/brands/marblerush/5423_UltimateSet_web_manual-01.pdf) steps 2-2, 2-7 and 2-10 suggest a three-level difference. The shape, pitch, tilt, friction and cycle time are hypotheses. The presence of eight pockets, a retaining plate and slant follows the [existing model](../../../../../src/components/ferry.js). The original 60 mm rise must remain reproducible.

Use pitch p in metres. Design for a 5p run and 3p rise. Keep 16 mm pocket radius, 38 mm depth, 21.6 mm sphere and the original fixed shaft speed, 8 s/revolution. With lean angle a, the required rise in rotor coordinates is (3 cos(a) + 5 sin(a)) p. Each pocket can lift by at most two ring radii. Around a = 0.18 rad the limit is 3.85 p. Screen ring radii of 2.10, 2.25, 2.40 p and slants of 0.14, 0.18, 0.22 rad. Keep the radius including housing below 3 p. Test p = 40, 56, 60 mm. At each setting combine 0.20 and 0.65 m/s feed with phases 0, 0.33 and 0.67 s, covering the one-second interval between pockets. Use B (2 g) with sliding friction 0.15, intake and rotor friction 0.18 and catch/retainer friction 0.25. These are dry-contact sensitivity assumptions. The model has no separate rolling resistance, air drag, motor stall or finite torque curve. Friction and restitution need calibration.

The feed is an 80 mm level guide. The receiving guide is 120 mm long. Require the sphere to cross the intake, pass the actual raised outlet moving forward and roll 80 mm into the receiving guide within 8 s of launch. Observe all misses. Compare neighboring parameters and favor the center of a continuous passing region. Keep lateral launch errors, speed variation, inelastic impacts, untested phases, other material C (4 g), friction variation and repeated loading as subsequent independent checks. Remove the motor, retainer, floor and the outlet separately to localize failures. Success is a candidate lift only. The supported footprint, casing, bearing clearance, rotor pitch, seam fit and the discharge velocity still need measurements on hardware.

The first centered run entered at tick 145, exited at 4317 with forward speed 0.425 m/s and reached the receiving check at 4508. Across the 40 and 56 mm screen so far, the proposed center survives. Independently test ratio 2.25 and tilt 0.18 at each pitch in twelve retained worlds per pitch. Cross two surface pairs (wheel/ball friction 0.12/0.10 and 0.24/0.22), phases 0.13, 0.47, 0.84 s and step rates 900 and 1080 Hz. Each world admits four fresh spheres successively. For all launches the rolling angular velocity matches the initial horizontal velocity. B,C,C,B enter with initial forward speeds 0.12, 0.35, 0.50, 0.80 m/s, offsets +10, −10, +5, −5 mm and transverse speeds 0, +0.03, −0.03, +0.04 m/s respectively. After crossing the end of the observation region each sphere is collected. Keep the shaft moving and the same world for the next release. Try the motor stopped halfway between pockets, rear retainer absent, intake floor absent and outlet floor absent separately from speed 0.4 m/s for B and C. Require each launch to complete before its deadline, each negative control to stop before the receiver. Report partial success if any fail.

## Discharge joint intervention

With a square-ended wall in the inclined wheel frame, each outlet wall intersects the first downstream bend. The upper edge on an untrimmed 50 mm high wall extends by roughly 9 mm at tilt 0.18 rad. Set the local terminal quadrilateral of each guide to the exact downstream-facing plane (option `trim:true`), retaining its inner taper and floor. The new surfaces are closed triangular meshes on rigid bodies. Re-run the same grid, validation and cuts, retaining both sets of trials. Require the two static intersections with the bend to disappear and each screen to pass. A passing straight-guide experiment alone cannot establish performance on entry to a turn.

## Results and limits

Each of the two wall variants completed every test below. The second run uses the same inputs for a controlled comparison. The holdout consists of the 36 retained worlds, independent of the initial grid.

| Experiment per variant | Observed |
| --- | --- |
| 3 pitches × 3 ring radii × 3 slants × 3 phases × 2 speeds | 162/162 correct directed exits |
| 36 retained worlds × 4 launches | 144/144 correct exits |
| Stopped motor | 6/6 timed out before discharge |
| Missing intake floor, retaining plate or discharge floor | 18/18 escaped |
| Mitered walls at the first downstream bend in the loop | Both static intersection witnesses gone |

At 2.25 p radius and 0.18 rad tilt the mitered assembly took 3.569–4.533 s from entry to discharge in the holdout. Forward velocity at the exit was 0.331–0.430 m/s. The sphere center crossed 13.5–13.9 mm to one side of the center line. Preserve the 60 mm wide receiver and check the entry to a bend independently.

At p = 60 mm, this candidate has 300 mm horizontal reach, 180 mm net lift, 314 mm nominal rotor diameter and 38 mm depth. The old wheel retains 180 mm reach, 60 mm lift and 154 mm rotor diameter. The enlarged wheel is an **experimental part**. The three-level requirement applies to its mouths. The moving wheel needs a separate clearance allowance. At this pitch reserve three cells on each side of the center line, one below the intake and five above it. The tilted bottom of the feed deck projects about 1.4 mm into the space beneath the preceding mouth. Check connector clearance, foot locations, casing and load support before assembly. Measure pitch, pocket center radius, tilt, backing-plate edge and drive speed to compare this hypothesis with a physical kit.

For an upper face of the seat level with the retainer's lowest corner, the nominal 60 mm experiment has 1.279 mm of vertical clearance to the moving collision mesh over a full revolution. To check the sweep, express vertical as a unit vector u in the wheel frame. Relative to the hub, a vertex (x,y,z) reaches minimum height z u_z − hypot(x,y) hypot(u_x,u_y) under rotation about local z. Take the minimum over the corners of all 184 boxes. This bound does not cover an enlarged housing, shaft deflection, connectors or manufacturing tolerances.

The passive aperture has no retained logical state. The motor remembers its continuous shaft angle. B and C cross the same channel. The tester rolls each marble into the first guide from 60 mm upstream, under gravity 9.81 m/s² with zero restitution and 12 solver iterations per tick. The tray, walls and plate do the work. Every run reports initial settings, actual ingress and discharge ticks, position and velocity and the final observation or failure. Positions, time and mass are in SI units. A stopped actuator leaves the feed blocked. Observers never move a body.

## Replay

[Wheel and parameters](wheel.mjs) · [Fixture](wheel-test.mjs) · [444 raw world records](wheel-receipts.jsonl.gz) · [Full loop](protocol.md)

Run below with Node 24 and Bash in this directory. The quick test checks both materials and a stopped shaft at every pitch. It also casts rays through each rendered aperture at two phases and checks that both skins and collision meshes end on the discharge plane. The full comparison replays the original and mitered variants in archive order.

```bash
node wheel-test.mjs quick
node wheel-test.mjs trial '{"trim":true,"pitch":0.06,"trials":[{"material":"B"},{"material":"C"}]}'
for flag in '' --trim
do
  for test in grid validate cuts
  do
    node wheel-test.mjs "$test" $flag
  done
done | cmp - <(gzip -dc wheel-receipts.jsonl.gz)
```
