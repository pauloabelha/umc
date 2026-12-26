# A physical joint need not be the bit's proof boundary

Two default 300 mm StraightTrack components were connected to the
original proposed rocker using actual Circuit port-frame validation.
Neither source component was altered. Both track boxes are model
estimates; no claim of stock fit, supports, manufacturing tolerance or
real hardware. Twenty fresh releases, ten launch/pose cases at each of
960 and 1920 Hz; the same original marble was observed from the
inlet to the appropriate receiver's outlet without any reinitialization.
Read-only angular and contact instrumentation only.

All 20 nominal modeled traversals pass the prespecified outlet and
retained-pose test. Each receiver exits on the correct side; the two
resolutions differ in total receiver exit time by up to 111.459 ms.
There is no trap or return path beyond the receiver's open output and
no claim that an autonomous loop is closed.

## The negative result

Every receiver's first recorded positive normal impulse precedes the
previous bare-fixture whole-clearance guard (left <= -13 mm, right >=
193 mm). Nineteen occur before the public gate outlet crosses; the
remaining one occurs on the same sampled tick. At 960 Hz, the ten
public gate exit ticks match the corresponding bare first releases,
but the ball positions differ, up to about 0.092 mm vertically.
Equal outlet names/timestamps are not equal physical states.
Consequently a proof that depends on absence of receiver interaction
until the bare-fixture guard cannot be applied to this connected seam.

## A different internal cut

The nominal moving rocker projection is [44,136] mm; source receiver
boxes project into x <= 1 mm (left) or x >= 179 mm (right), using
conservative 1 mm projection margins. A radius-11 mm marble therefore
cannot contact the moving rocker or either receiver while its centre
is in the left corridor [13,32] or right corridor [148,167] mm.
**The fixed outlet floor may still touch the marble.** These are
interior separation cuts, not additional physical ports or complete
fixture clearance. The retained-state proof and transport proof can
use different cuts, with a composite seam contract relating them.

All 20 sampled runs enter the appropriate corridor with outward
velocity and satisfy the candidate retention-entry energy bounds of
the previous isolated rocker proof (correct tilt, .35 <= |theta| <=
.401 rad, angular speed <=6 rad/s). Only 11/20 are already within the
earlier diagnostic tight pose and angular-speed readiness predicate
at this cut. First recorded receiver positive impulses follow the
corridor sample by 51.563–70.834 ms, and last moving-rocker impulses
precede first receiver impulses by 70.313–101.563 ms. No later sampled
rocker impulse or return across the early clearance plane occurs.
No claim about unsampled contact or all trajectories. The retained
state still requires a validated energy law and no recontact; a
receiver can exert a backward impulse, so the outward region is not
an invariant merely because the sphere entered the corridor.

Nine named Lean theorems check the integer projection separation,
strict non-interference guard, the x=200/centre=189 counterexample,
nonempty earlier corridors and the failure of inferring permanent
clearance. The earlier cut helps organize proof obligations without
pretending the fixture is independent at the public port. Continuous
hybrid flow, joint/impact fidelity, next admission, physically
calibrated tolerances and actual stocked connections remain open.

## Reproduction

Copy the original fixture using the 55 pinned files in
../rocker-readiness/source.sha256; run the exact verification then
../rocker-readiness/instrument.py and ../ramp-lip/instrument_all_contacts.py.
Copy seam.mjs and extract-fixture.mjs into that isolated copy's root.
Run node seam.mjs and node extract-fixture.mjs. The latter emits the
full source-derived box projections and aligned ports without simulation.
The raw JSON stream is preserved losslessly as seam-receipt.json.gz
(deterministic gzip mtime=0; 37,692 recorded state samples).
Run python verify.py independently with the fixture, frozen bare
receipt and this raw receipt; it reconstructs scope and all counts.
The recorded float32 initialization is checked within 10 nm of the
declared initial coordinates; maximum actual difference 3.58 nm.
This tolerance is for serialized simulator positions, not stock
manufacturing accuracy. Lean 4.24.0: lean -DwarningAsError=true ReceiverSeam.lean.

## A sufficient no-return condition on an ideal receiving rail

For a sphere on a level floor, let v denote the outward translation
speed and u the outward rolling-equivalent speed (mirrored -r omega_z).
At the bottom point the outward slip is v-u. A horizontal friction
impulse opposing slip transfers speed between these two coordinates:
if v>=u, v'=v-a and u'=u+b, with a=|J_x|/m, b=r²|J_x|/I;
mirror the signs for v<u. For an ideal sphere I=2mr²/5. If the impulse
does not overshoot rolling (a+b<=|v-u|), both new speeds stay in the
old interval [min(v,u),max(v,u)]. Continuous single-floor isotropic
Coulomb friction gives this kind of contraction before sticking under
the stated ideal assumptions; other horizontal forces, wall contact,
coupled impacts, overshoot and real resistance models are not covered.

RailNoReturn.lean checks the conditional discrete update and its
finite repeated-use envelope, the persistence of positive translation,
nonnegative drift and an overshoot counterexample. It does not prove
the Rapier step satisfies the exact impulse law or mechanize Newton's
continuous flow. The ratio a:b is deliberately overapproximated so the
conditional proof does not depend on the precise ideal inertia.

The independent verify_rail.py examines the existing 20 post-full-guard
suffixes, 15,649 recorded states / 15,629 update pairs. All sampled
contacts are with the chosen receiver floor only (both solver and
positive impulse records); no side-wall or gate contact. At guard,
outward v=0.455888–0.607912 m/s, outward u=0.461485–0.530517 m/s.
Every recorded speed remains in its own initial two-speed hull and
the outward position is monotone. Exact rational checks of the
recorded decimal values find tiny one-step non-monotonic hull
deviations: at most 1.014 micrometres/s lower-hull decrease and
2.518 micrometres/s upper-hull increase. Thus the exact per-step
conditional ideal law is not being asserted of the numerical solver.
No new simulations or real measurements are inferred.

This is a candidate sufficient no-return argument after the entire
gate clears. It does not bridge the earlier interior corridor to
this later floor-only interval: the composite seam includes receiver
impact before the public outlet and possibly multiple fixed surfaces.
A full proof still needs the joint seam contact dynamics, validated
admissible entry, no backward escape, and readiness for the next call.

## The remaining coupled seam admits a quantitative proof template

[The impulse-budget diagnostic](impulse-budget/README.md) reconstructs
2,441 seam update pairs from read-only extra manifold observations,
while reproducing all 37,692 original state samples exactly.
The stored absolute longitudinal impulse bounds are 7.732–14.759%
of initial outward momentum, but stored impulses do not capture every
observed per-step momentum change: 582 discrepancies, maximal
8.861e-6 N s excess. Five named Lean theorems make the missing
residual bound explicit rather than pretending it is zero.
A separately validated residual and contact budget below the initial
momentum would suffice for the no-reversal part of the seam contract.
