# Sphere at the inlet lip: contact must change regime

This checkpoint extends the nominal ideal rolling model of the preceding
inlet and ramp-lip experiments. It is a conditional mathematical model,
not a certified stock VTech physical transition. No new solver trials
are claimed: the numerical section reanalyzes the frozen 42 prior trials.

## Why the edge matters

The actual cuboid top-edge corner is at (y,z)=(53+26/sqrt(170),
65+2/sqrt(170)) mm, not the centerline corner (53,65). In the
vertical plane, an isolated sphere in continuous contact with the edge
has center relative to the edge (r cos(theta), r sin(theta)). Theta
increases downhill, beginning at arctan(1/13). Its tangential direction
is (-sin(theta), cos(theta)). Assume a rigid stationary sharp edge,
homogeneous sphere (I=2mr²/5), no other contact, zero rolling resistance,
and static rolling whenever feasible. Take g=9810 mm/s², r in
[10.9,11.1] mm, and lip speed v0 in [253,260] mm/s from ramp-lip.

Newton's radial equation gives N/m = g cos(theta) - v²/r, so an
immediate unsupported drop is not the smooth solution at the lip:
the predicted inward acceleration of a free falling sphere exceeds
the curvature requirement of the constrained rolling trajectory.
The nonnegative outward reaction required by the latter is >3500 mm/s²
per unit mass. For tangential friction F opposing downhill motion,
m dv/dt=mg sin(theta)-F and I d(omega)/dt=rF with v=r omega,
therefore F/m=(2/7)g sin(theta). Conservation of kinetic plus
gravitational energy (the ideal rolling contact does no work) gives

    v²/r = v0²/r + (10/7)g(cos(theta0)-cos(theta)).
    N/m  = (17/7)g cos(theta) - v0²/r - (10/7)g cos(theta0).

At our assumed coefficient mu=.1, the static cone F<=mu N initially
holds. On the rolling branch N decreases and F increases as theta
increases in the first quadrant. Exact rational endpoint bounds:

| Position | Reaction N/m (mm/s²) | Static cone |
|---|---:|---|
| Lip | >3500 | satisfied |
| sin(theta)=0.1 | >3500 | satisfied |
| sin(theta)=0.2 | 3100–3700 | violated |

Consequently, on this hypothetical continuous rolling branch, loss
of static feasibility occurs strictly between those two sines, while
the normal reaction remains positive. The ideal model must change
contact regime (slip rather than maintaining pure rolling); this is
not an actual separation time, a proof of the later sliding trajectory,
or a proof that surrounding surfaces cannot intervene. A different
friction law, rounded edge, compliance or simultaneous contact can
change the result. Real coefficient and edge dimensions are unmeasured.

The exact inequalities in bounds.py use Fraction and outward cosine
bounds verified by squaring. EdgeRegime.lean independently checks
ten arithmetic/monotonicity propositions and the nominal trace tick
witness; no custom axioms or sorry. Lean does not prove Newton's
equations, numerical solver correctness, or the real trajectory.

## What the stored solver receipts actually say

Reanalysis of all 42 independent prior launch cases distinguishes
positive stored floor manifold impulses from solver-active contacts.
Before the first rocker solver contact, positive floor impulses occur
5–24 sampled ticks AFTER crossing the lip (all 42 cases), whereas solver
contacts persist 32–47 ticks after lip. Their final solver-active sample
is 10–41 ticks later than their last positive impulse sample. Thus
counting contact records alone overstates the observed force-bearing
interval. Some contacts may be predictive; stored impulses are not
continuous force measurements. This cannot establish exact separation.

The nominal x=86,y=73,z=5,r=11 case, raw left pose, has sampled lip
at tick 459, later positive floor impulse at tick 465, then the first
rocker solver contact at tick 510. A naive immediate-flight model fails
even if one discards predictive zero-impulse contacts. Across the
positive-impulse samples, sphere-edge radial residual reaches 0.0853 mm
and tangential slip residual 65.1203 mm/s. Last positive-impulse sample
sines range 0.2026–0.6681; 16 cases have other solver contacts before
the first rocker. None supports treating the whole transition as ideal
no-slip edge rolling. Do not fit the coefficient to these traces:
the numerical contact law, geometry, multiple constraints and sampling
differ from the hand model.

## Reproduce
Verify the existing ramp-lip SHA256SUMS first, then run
`python bounds.py`, `python analyze.py`, and
`python verify.py`. The analyzer pins the source bytes by SHA-256.
Run Lean 4.24.0 with warnings as errors on EdgeRegime.lean and audit
the ten propositions. This checkpoint leaves the actual coupled
sliding/flight/rocker-impact and measured-hardware contracts open.
