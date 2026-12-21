# Empty intake: solid slot and underside linkage

Before running: compare a rigid underside linkage and widened transverse slot
against the same moving assembly without the surrounding rails, and against
the same assembly with the old narrow rail gap. Preserve solid supports in
the candidate. Keep the 11 mm ball radius as a dimensional reference, but
use no ball or actuator in this experiment. Start below the track at -41 mm,
and test 960 and 1920 Hz at gravity -9.81 m/s². Test original target 0 and a
single fixed preload target +13 mm, selected from the archived bare sag.
The latter may reach the existing +1 mm travel stop.

Accept clearance only if there are no support contacts over the full
commanded sweep from -58 mm to +1 mm using the bare assembly's observed
orientation, no actual contacts in the dynamic run and the final guided
position matches the bare control within 1 mm at both rates. Report separately
whether the barrier top reaches 22 mm (one ball diameter at the slot center)
within 1 second. This is a dimensional check only, not evidence for either
ball blocking or usable docking. No acceptance by sensor replacement.

## Follow-up: solver scale, frozen after the initial failure

The first run (archived intact) counted speculative manifolds as contacts.
The installed solver advertises a 20 mm prediction distance and 5 mm
allowed error at lengthUnit 1. Repeat unchanged bodies with lengthUnit 1
and 0.06, the existing lattice pitch in meters. Do not change the timestep
or disable colliders. Report speculative manifolds separately from signed
contact distance and peak normal impulse. Report actual fixed-support
contact as nonpositive distance or positive normal impulse above 1e-7 N·s.
Use analytic OBB support separation over the entire continuous vertical
travel for the candidate, not pose sampling alone. Preserve all controls.

Add the original, unmodified two-collider slider with the narrow track at
both scales before interpreting the cause of its failure. It has a distinct
side follower whose x projection overlaps the wall and must not be declared
fixed by correcting the scale alone. For the new rigid linkage, certify
clearance independently using disjoint axis projections of its swept boxes
and the solid supports. Use clearance >0.5 mm for every pair in the widened
build, distinct from the solver-scale dynamic gate.
