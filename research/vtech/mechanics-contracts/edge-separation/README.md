# A conditional separation envelope for the inlet edge

The previous checkpoint established that no-slip rolling cannot persist
through the entire corner. This one supplies the next ideal mechanical
regime, not a shortcut across it. It assumes nominal sharp rectangular
geometry, a rigid homogeneous sphere, one stationary contact, equal
static and kinetic Coulomb coefficients mu=0.1, no rolling resistance,
and a fixed transverse spin axis. These assumptions are not calibrated
properties of the actual toy.

## Positive slip until the normal reaction vanishes

Write g=9810 mm/s², r in [10.9,11.1] mm, lip speed v0 in [253,260]
mm/s, angle theta as in edge-regime, and let

    u = v²/r,   q = N/m = g cos(theta)-u.

At the end of rolling, F/m=(2/7)g sin(theta_s)=mu*q_s,
with sin(theta_s) in (0.1,0.2). On the ensuing positive-slip
branch, F/m=mu*q. In continuous time the tangential acceleration
and spin satisfy

    dv/dt = g sin(theta)-mu*q,
    r*d(omega)/dt = (5/2)*mu*q,
    d(theta)/dt = v/r.

Since v>0, take angle as the independent variable and eliminate time:

    du/d(theta) = 2g sin(theta)-2mu*q,
    dq/d(theta) = -3g sin(theta)+2mu*q.

The second equation is linear. At the rolling-to-slip transition,
q_s=(20/7)g sin(theta_s). The initial q is below 4100 mm/s²
(the rolling branch is decreasing). Thus, as long as q>=0 and
theta is in the considered first-quadrant interval,
q' <= -3g*0.1+0.2*4100<0. The comparison proves q cannot cross
4100 upwards, because the derivative there is already negative.
Also dv/dt>=g*0.1-0.1*4100>0. The slip speed v-r*omega starts
at zero; its derivative g sin(theta)-(7/2)mu*q starts at zero
and becomes strictly positive as sin grows and q decreases.
Therefore the assumed friction direction is self-consistent.
Positive speed ensures that a regular solution on this bounded
angle interval is reached in finite time if q has not vanished.
The first zero of the strictly decreasing q is unique.

## Exact endpoint argument, no numerical integration

At the slip transition q_s>(20/7)g*0.1, cos(theta_s)<.995.
As q' >= -3g sin(theta) whenever q>=0, integration up to an
angle with cosine c gives q >= q_s-3g(cos(theta_s)-c).
Even at c=.9, the lower bound is 981/140 mm/s² (>0).
Hence separation cannot occur before this angle.

Conversely suppose positive reaction persisted to c=.8.
On the sliding branch u' >= 2g sin(theta)-820 and
u_s>=253²/11.1. Its elapsed angle is <.65 rad:
cos(.65)<=1-.65²/2+.65⁴/24<.8 (Taylor alternating bound),
while theta_s>0. With cos(theta_s)>.9797, integration yields

    u > 253²/11.1 + 2g(.9797-.8) - 820*.65
      > 8759 mm/s² > 7848 = g*.8.

This contradicts q>=0. The unique first zero occurs in the
interior 0.8<cos(theta)<0.9. At this zero the positive-slip
continuation would require negative normal reaction if contact
were continued. In the unilateral rigid model this is the
separation event, not a logical output or a rocker strike.
The ballistic extension is not analyzed here beyond the local
contact loss.

## Other bodies are clear up to that event in the exact ideal geometry

The actual top edge is (y,z)=(53+26/sqrt(170),65+2/sqrt(170)) mm.
The center moves on the circle of radius r around this edge,
with fixed x in [86,94]. As theta is between the original face
normal and the departure angle (<.65 radians), the closest point
on the intended floor remains on its top edge. The sphere bottom
stays above 52.77 mm; the ideal hinge/rotor upper AABB is at most
50.8 mm (see ramp-lip), front cheek at most 48 mm and exit-floor
upper bound 3 mm. The sphere's z maximum is less than 113 mm,
before the back cheek; wall x clearance remains at least 1.9 mm.
These sufficient AABB bounds do not rely on the solver or impose
a hidden trajectory correction. They assume the nominal exact
geometry and rotor restricted to the stated hinge interval,
not manufacturing tolerances.

## Resulting enclosure at ideal separation

| Quantity | Conservative bound |
|---|---|
| Post-lip elapsed time | 12–29 ms |
| x | original 86–94 mm |
| y | 63.7–65.0 mm |
| z | 69.8–72.0 mm |
| Tangential speed | 292–314 mm/s |
| Vertical velocity | downward, 127–189 mm/s |
| Forward z velocity | 233–283 mm/s |
| Spin | 22–29 rad/s |

At separation v²=gr cos(theta). Monotone speed during both regimes
bounds the preceding speeds between 253 and 314 mm/s. The angle
difference is at least its sine difference >.435-.077=.358 radians
and at most .65 radians, yielding the stated time enclosure. Spin
is nondecreasing under positive friction, with v/r strictly above
omega on the slipping branch. Exact Fraction endpoint checks in
bounds.py generate bounds.json; fourteen arithmetic lemmas in
EdgeSeparation.lean are axiom-free (Lean 4.24.0, warnings as errors).
The continuous ODE and comparison proofs are supplied here in prose,
not mechanized in Lean.

## Scope and reproduction

No new solver trials. The earlier archived Rapier traces use a finite
time step, predictive manifolds and a different contact implementation;
their last positive impulse is not a certified separation event.
These hand-derived bounds are not qualified against measured stock
hardware. Further dynamics must prove clearance or contact with the
next body, then rocker impact, exit and readiness. No gate closure.

Run `python bounds.py`, Lean with `-DwarningAsError=true` on
EdgeSeparation.lean, and `sha256sum -c SHA256SUMS`. The sibling
inlet-capture, ramp-lip and edge-regime evidence fixes geometry and
preconditions for these inequalities.
