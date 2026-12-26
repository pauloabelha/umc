# Ramp lip: why the moving-lever handoff is not simple free flight

Previous inlet-rolling proof ends at z=50mm, an interior plane. This
extension reaches the lip of the nominal slope, where the tangent foot
of the sphere first attains the top-face edge. It does NOT assume that
contact ceases there, and it distinguishes solver-active contact from
actual joint positive impulse. No stock part qualification or complete
rocker model.

## Conditional hand proof up to the lip

With the prior ideal model's rolling assumptions, normal (0,13,1)/sqrt170
and downhill tangent (0,-1,13)/sqrt170, at the lip the centre is

    z = 65 + (r+2)/sqrt170,
    y = 53 + 13(r+2)/sqrt170.

For hypothetical radius 10.9..11.1 mm, z lies (65.9,66.1) mm and
sphere bottom >54.9 mm. For fixed hinge, |angle|<=0.4, bounding board
vertical extent by 25+45(0.4)+2=45 mm and divider by
25+25+2(0.4)=50.8 mm using sin<=0.4, cos<=1, entire rotor is below
sphere until lip. Front cheek ymax48, outlet floors ymax<=3,
back cheek z>=113 > ball front, prior x wall clearance holds.
Throughout ideal rolling on face, y(bottom) is decreasing, thus lip
bound suffices until then. Remaining z travel lies (59.9,62.1) mm,
previous constant z acceleration and entrance-speed bounds give
first lip (445,468) ms of rolling and (460,495) ms from launch,
z speed (253,259) mm/s, tangent (253,260) mm/s.
Proof is for exact ideal model up to the planar endpoint, not solver
trajectory or possible subsequent edge contact. LipEnvelope.lean has
eight exact cross-multiplied endpoint/interval and numeric-witness
declarations; all axiom free in Lean 4.24.0 warnings-as-errors.

## Independent nominal solver comparison; counterexample retained

Frozen PROTOCOL.md before run. 42 same launch cases as previous inlet
study, original Rapier dynamics, read-only additional body/contact
observer. All 42 first sampled lip crossing times and tangent speeds
match frozen 2ms / 5mm/s tolerances; max 0.600253ms and 0.287954mm/s.
42/42 expected logical exits. In the receipt lastFloor means the last
solver-active floor sample in the prefix up to AND INCLUDING first
rocker solver contact (not necessarily the last ever floor contact).
**42/42** have active inlet-floor solver contact >2 ticks after lip:
last observed in this prefix 33..47 ticks later (34.375..48.958ms).
24/42 have floor and rocker solver contacts both active at the first
rocker solver sample; no recorded joint positive normal impulses in
the retained prefix through three ticks after first rocker. This is
not evidence of simultaneous force impulses, and CCD/substep/predictive
contacts may differ from the sampled manifold. Sixteen cases have an
observed wall solver record before rocker after lip. 18/42 have a
strictly contact-free sampled interval from last floor to first rocker
(3..7 intermediate ticks), all fit the frozen simple gravity-flight
model (max .003114 mm position and .000762 mm/s velocity error).
Other 24 have simultaneous floor/rocker solver contact, so we cannot
use a universal edge→free-flight→lever decomposition. Observed case
x86,y73,z5,r11, raw pose right: lip tick459 and floor+rocker tick492.
This gives a concrete counterexample to the *sampled* immediate-flight
assumption, not proof actual collision or force overlap at the lip.

## Reproduce
Use same source archive as ../rocker-readiness, verify source.sha256,
apply its angular velocity snapshot instrument in isolated copy;
apply instrument_all_contacts.py and copy lip.mjs into project root.
Run node lip.mjs, move lip-receipt.json here. python verify.py, python
bounds.py, lean -DwarningAsError=true LipEnvelope.lean.
Source-model observations are not physical hardware evidence, no continuous
robust proof beyond the top-face lip. Next: local rounded-sphere edge
contact with possible slip and wall/lever transition, include coupled
constraints or a mechanically separated transport interface rather than
forcing a ballistic shortcut. Do not claim full rocker certificate.
