# Beveled bridge: fixed clearance, conservative dynamic-gate failure

A passive 48 mm wide plate with 2 mm thickness fits between the two
measured top edges, with 0.05 mm setback and beveled ends. All 14
fixed-part SAT tests are positive, smallest 0.049354 mm. No physical
mounting feasibility is claimed at that tiny nominal clearance.

The predeclared conservative moving sphere's longitudinal intervals
overlap the plate by 1.58 and 8.22 mm, so no populated trial ran.
A supplemental exact all-phase longitudinal projection checks the
actual spinning rotor geometry. For each rotated box corner it
keeps local y fixed and maximizes the projection of the x/z radius
onto the world z axis. It finds actual positive separation for both
rotors. That is a false negative of the conservative test, not a
collision or permission to retroactively pass the frozen gate.
The exact certificate provides a prospective replacement test
without modifying geometry. Motor housings/supports and manufacturing
tolerance still need qualification.

From UMC root:
```sh
D=research/shared-toggle/tandem-edge-bridge
bash "$D/check-clearance.sh" >/tmp/umc-conservative.json 2>/tmp/umc-exact.json
cmp "$D/clearance.json" /tmp/umc-conservative.json
cmp "$D/exact-z.json" /tmp/umc-exact.json
```
