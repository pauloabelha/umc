# Nominal inlet: first impact and rolling to an interior plane

The exact first-contact envelope from ../inlet-capture is the precondition.
This is a new **conditional mechanical hand proof** of a deliberately
simplified model, with a continuous candidate input box and exact arithmetic
certificates. It is not a verified model of a stock part, general contact
solver, full rocker transition, or claim about the actual toy.

## Impact and rolling derivation

The inclined face has downhill tangent t=(0,-1,13)/sqrt170 and outward
normal n=(0,13,1)/sqrt170. Gravity is 9810 mm/s² downwards. Let V>0 be
the vertical speed at first tangency as previously bounded, m>0 mass,
r>0 radius, I=2mr²/5 inertia of a homogeneous solid sphere. Before impact
there is zero angular speed, inward normal speed V cos(theta) and downhill
tangential speed v=V sin(theta), where tan(theta)=1/13.

For fixed face, single-point Newton zero-restitution impact, normal impulse
m V cos(theta) sets post-normal motion to zero. Under Coulomb
maximum-dissipation/sticking impulse law, the retarding tangential impulse
j>0 solves m v'=m v-j, I omega'=r j, v'=r omega'. Hence
j=(2/7)mv and v'=(5/7)v. Ratio j/Jnormal=(2/7)tan(theta)=2/91.
Effective friction at least 2/91 suffices in this ideal model.
The exact source simulator uses floor friction .2, ball 0 and its exported
Rapier ColliderDesc defaults Average, yielding .1; both restitution zero.
This is a nominal numerical model coefficient, not measured toy material.
No-slip impact is not justified when mu=0: positive approach tangential
momentum cannot simultaneously retain zero friction impulse and roll.

While rolling without rolling resistance, N=mg cos(theta)>0. Newton and
Euler equations m dv'/dt=mg sin(theta)-F and I d(omega)/dt=r F, with
v'=r omega, give acceleration (5/7)g sin(theta) and tangential friction
F=(2/7)mg sin(theta). Its ratio to N is again 2/91. Thus the solution
respects the assumed static Coulomb cone and sustained contact in this
ideal isolated model. It keeps x fixed, moves monotonically downhill
and has no competing body along z from 4..6 to 50 mm: previous wall
bounding-box clearance still applies, y remains 67..71 mm, local floor
tangent coordinate is in (-30,17) strictly inside half-length >32.596,
and the sphere never reaches z=63 (z_max + r_max = 61.1).
We have not proved that arbitrary non-smooth contact laws/rigid-body
implementations select this solution, or analyzed the later rocker impact.

The z acceleration is exactly 63765/119 mm/s², in (535,536).
Initial z speed is in (8,15) mm/s. For target interior plane z=50,
required z displacement 44..46 mm, the monotone equation
d = v_z0*t + a_z*t²/2 has a unique positive root bracketed by 0.378 and
0.401 seconds (strict endpoint comparisons). Combining the previous
free flight yields launch-to-plane time (0.393,0.428) seconds. Energy
identity v_z²=v_z0²+2 a_z d, conversion by cos(theta), and radius bounds
give target tangent speed (217,224) mm/s and spin (19.5,20.6) rad/s.
The plane is still inside the inlet; it is not a physical output port or
the later sampled rocker contact region.

## Independent numerical comparison, thresholds frozen first

PROTOCOL.md was set before replay. The solver retained original source
nominal geometry and mechanics; 10 nominal cases (five offsets, both
poses) and 32 corners of expanded candidate launch domain (both poses).
The radius changes keep the original mass; the ideal model's rotational
inertia is for a homogeneous sphere. The diagnostic compares the first
sample crossing the interior plane, not every point on the trajectory.
Read-only spin observer reused from ../rocker-readiness. All 42/42 crossed
and passed frozen pointwise tolerances (2ms, 5mm/s speed, 5mm/s slip,
0.2mm normal centre):
maximum errors 1.045358ms, 0.311119mm/s, 0.803360mm/s, 0.078533mm.
The comparison covers sampled initial states, not proof of a continuum
for the solver; no actual material validation. A good match at a plane
does not imply uniqueness of contacts elsewhere. Negative mu=0 is an
analytic counterexample to the assumed no-slip impact condition; not an
observed simulation trial. All source changes are read-only measurements
and chosen external releases. No hidden resets/steering during a trial.

## Reproduce and verify

Check archived source hashes and use the same isolated, instrumented model
from ../rocker-readiness (the angular-velocity instrumentation only).
Copy compare.mjs into that project root, run node compare.mjs and move
comparison.json to this evidence directory. Run python verify.py and
python bounds.py; latter consumes ../inlet-capture/exact-envelope.json.
Lean 4.24.0 -- warningAsError: RollingImpact.lean has ten checked
declarations, standard axioms or none, zero sorry/custom. impulse_split
and frictionless_negative prove exact scaled-integer momentum
relations; other lemmas are exact rational endpoint cross-multiplications.
The real-valued impact/rolling argument remains a hand proof explicitly
conditional on the stated laws, not a real ODE or contact-model
formalization in Lean. Preserve source geometry, assumptions, proof and
comparison together. Next: transition at the end of the ramp/down to
the moving lever, including competing contacts, rebound and mechanism
inertia, with negative cases before attempting any full switch certificate.
