# Source-derived analytic first-contact inlet certificate

This is one concrete conditional L0.5 result for the **proposed** T-gate
geometry from the archived source, not an identified stock VTech part.
No new rigid-body simulation or physical experiment. Scope and candidate
continuous input domain were frozen in PROTOCOL.md. It is a narrowly
limited analytic result before the first impact, not the switch proof.

## Why first contact is really on the floor in this ideal model

Work in mm for mechanical correspondence, not UMC lattice semantics.
The sphere is released with zero velocity and spin; absent contact it has
x(t)=x0, z(t)=z0, y(t)=y0-9810*t²/2. Assume nominal rigid fixed bodies and
rocker rotating about its fixed global z axis. Input box x=[86,94],
y=[72,74], z=[4,6], radius=[10.9,11.1] is a hypothetical test envelope
around source launch (90,73,5,r=11), not manufacturing evidence.

The source floor is a 68 mm wide rectangular box, thickness 4 mm, length
sqrt(65²+5²) mm, centered at (90,55.5,32.5). Its rotated local y normal is
(0,13,1)/sqrt170. Top-face signed offset is 2 mm. So the first tangency of
a sphere of radius r with the supporting plane is at center height

    Y = 55.5 + (r+2)*sqrt(170)/13 + (32.5-z0)/13.

The real arithmetic interval follows from monotonicity in positive
parameters, and 13.0384 < sqrt(170) < 13.0385 by positive squaring.
Exact rational endpoint evaluation yields 70.476566.. < Y < 70.831104..
mm, below the entire launch height range. For every y along this putative
precontact path, the normal projection of the sphere center onto the top
plane has x-local magnitude <=4 mm < half-width 34 mm, and the local
tangent coordinate along the sloping direction is strictly between −30 and
−27 mm, inside half-length >32.596 mm. (Orthogonal projection along the
normal preserves the tangent coordinate.) Thus the distance to the finite
floor box equals the distance to its top plane along the path, with the
nearest point in the face interior.

For either inlet wall, x half-extent is at most 2+7.5 mm: local half-width
2 times cos(yaw) and half-length times sin(yaw), exactly 7.5. Thus the
left wall's maximum x is <=73, the right wall's minimum x >=107 mm.
Our sphere never reaches either x AABB, with at least 1.9 mm separation.
The rest of the nominal geometry starts in z at 63 mm or more, beyond
the sphere's maximum z=17.1 mm. This includes the rotor, whose z extent
is invariant under rotation about its fixed z hinge. No competing body
can interrupt this analytic free flight under these hypotheses. First
contact occurs exactly once for this monotone vertical approach, at the
top face's interior. The exact positive fall interval is
[1.168896...,3.523434...] mm; 15ms < sqrt(2*(y0-Y)/9810) < 27ms.
The pre-impact downward speed magnitude is between .14715 and .26487 m/s.
None of these statements asserts the post-impact motion or actual measured
geometry, Coulomb law uniqueness, capture after bounce, or mechanism reuse.

## What was checked

- extract.mjs uses the archived source to export actual shape/port/launch
  descriptions. verify.py checks the numerical source representation
  against intended exact dimensional literals, to 1e-12 m/coordinate;
  the geometric proof is for the nominal exact interpretation, not an
  error bound on the numerical solver or real manufactured part.
- verify.py checks exact Fraction interval endpoints, square-root
  enclosure, floor and other-solid separation, positive impact times
  and two deliberately insufficient candidate certificates.
- InletCapture.lean checks nine declarations: nonempty domain,
  root_enclosure, other_bodies_clear, height_bounds, tangent_interior,
  fall_bounds, endpoint_bounds, flight_time_endpoints, insufficient_inlet.
  The numeric inequalities quantify over integer-scaled coordinates and
  bounds, and exact endpoint arithmetic; the real-valued projection and
  monotonicity argument above remains a hand proof, not a Lean ODE library.
  All standard axioms only; warnings as errors; zero sorry/custom axioms.

Negative controls: a widened inlet to x=84 at r=11.1 fails the sufficient
wall separation inequality; it is not a demonstrated collision. Launch at
y=70 falls below the certified contact height and is excluded.
No inference of a physical stock fit or verified full switch.
Next: derive actual nonsmooth impact/rolling along the inlet, or qualify
the upstream mate and contact response with independent measurements.
The upstream latency contract needs this later segment: the 15–27 ms here
is first contact with the inlet rail, NOT the ~500ms arrival at the rocker.

Reproduce: from the original archived model root, run source.sha256 check
in sibling rocker-readiness/ and node --input-type=module - < extract.mjs
to recreate source-geometry.json (redirect to this evidence directory).
Then python verify.py and lean -DwarningAsError=true InletCapture.lean.
