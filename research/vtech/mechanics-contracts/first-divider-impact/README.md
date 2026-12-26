# The first strike is not the bit flip

The previous checkpoint locates first rocker contact in the conditional
ideal model. Here we show more: if the rocker starts at an exact stop,
the initial strike must be on its divider, not its board. The incident
impulse actually loads the **current** stop. A proof of a logical flip
therefore needs the subsequent motion, not merely the first collision.

## Geometry at the positive stop

Use the nominal proposed fixture: the hinge is (90,25,90) mm, board
local half-extents (45,2,22) mm, divider local box
[-2,2] x [0,25] x [-22,22] mm. The body has 0.2 board and 0.8
divider mass fractions; its nominal local center of mass is 10 mm
above the hinge. With positive angle 0.4, gravity loads the positive
stop. Assume a frictionless stationary unilateral hinge and stop which
holds the stated pose before impact. Negative pose is the mirror
under x→180−x and rotation→negative rotation.

Let d=x−90 in [-4,4] and H=y−25. For positive pose, local center
coordinates are X=d cos(0.4)+H sin(0.4), Y=−d sin(0.4)+H cos(0.4).
Taylor bounds yield .389<sin(.4)<.390 and .921<cos(.4)<.922.
At world y=47 (H=22), X lies between 4.87 and 12.268 mm,
Y between 18.702 and 21.844 mm. Since z lies in the local extent,
the nearest divider point has local x=2, y=Y and the same z.
Its distance X−2 is <10.268 mm, less than the minimum radius
10.9. A hypothetical contact-free trajectory therefore overlaps
the divider by world y=47, which is reached in less than 50 ms.
By continuity its first divider touch must be earlier.
Throughout y>=47 the local Y>18.7; the board top is Y=2 and
distance to it is greater than the maximum radius 11.1.
This excludes a board strike before the divider. The prior
ballistic checkpoint excluded every other fixed body up to y=25.
Hence first rocker contact is a divider contact in (5,50) ms
after separation, under the stated ideal assumptions.

## Why the initial impact loads the stop

At that contact q=(2,q_y) on the divider, with 18.7<q_y<=25.
The unit outward contact normal toward the sphere has n_x>1/4
and 0<=n_y<=1, because X−2>2.775 and norm of the displacement
is the sphere radius <=11.1. The sphere approaches the stationary
divider; for any nonzero compressive normal impulse J in the
ideal Coulomb cone, the normal impulse on the rotor is −J n.
Positive angular impulse about the hinge z has magnitude

    J (q_y*n_x − 2*n_y) > J (18.7/4 − 2) = 2.675 J mm.

With assumed impulse friction coefficient 0.1 the magnitude
of the opposing tangential-impulse moment is less than
0.1 J sqrt(2²+25²) < 2.6 J mm. Thus the incident impulse into
the positive stop has a strict positive lower margin 0.075 J mm.
The negative stop mirrors the sign. The assertion that this impulse
directly drives the rotor toward its opposite state is false in
this ideal model. This **does not** give the total impulse including
the simultaneous hinge-stop reaction. A stop with different
restitution/compliance could respond differently; we have not
computed the sphere's postimpact velocity or a later board collision.
No need to assume that the first impact alone flips the bit.

The rational comparisons in bounds.py and ten axiom-free Lean
declarations establish the numeric bounds (Lean 4.24.0,
warnings as errors); the geometry and Coulomb argument are in
prose, not a kernel proof of continuous multibody mechanics.

## Independent qualitative replay of earlier receipts

Reanalysis of the frozen 42 ramp-lip observations (source SHA pinned):
for every case, the rocker pose remains within 0.01 rad of its
initial stop at first rocker solver contact and all three following
saved ticks. Maximum departure 1.08e−8 rad. Zero of these first
samples, and zero of the four-tick prefixes, report positive stored
rocker normal impulse. These are predictive solver-contact records
and provide **no** evidence of the actual impact surface, its torque,
or a force-bearing first collision. They do reinforce the need to
distinguish arrival of a solver contact from a state-changing transition.
The next numerical experiment must observe through the first *positive*
rocker impulse and subsequent angular departure, with collider contact
point/normal and time preserved. Do not relabel this replay as new trials.

Run python bounds.py, python observations.py, Lean warnings-as-errors
on DividerImpact.lean, and sha256sum -c SHA256SUMS. No stock
qualification or logical transition theorem follows yet.
