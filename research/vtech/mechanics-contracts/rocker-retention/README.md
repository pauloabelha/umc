# Retention after an impact: an energy barrier, not a timing claim

A bit can remain correct even while its rocker moves. If the previous
marble is genuinely unable to recontact the rocker and nothing else
supplies enough work, crossing upright would require more energy than
the rocker has. This separates memory retention from the uncertain
initial-impact history. It does not prove the first flip, correct
outlet, isolation, clearance or when the next marble can safely enter.

## Conditional continuous argument

For an ideal rigid rocker, let the center of mass be d above its hinge
when upright, θ its signed angle from upright, I its inertia about that
hinge, ω angular speed and m its mass. Potential V=mgd cos θ up to a
constant. After the previous marble has cleared the *whole reachable
rocker*, choose a certified initial state (θ0,ω0) on the intended side.
If motion is continuous in angle, any reversal passes through θ=0.
At that point the potential has increased by

    B = mgd(1 - cos θ0).

If cumulative externally supplied positive work is at most W, losses
are nonnegative and the ledger includes every other stored-energy
source, kinetic energy at the upright witness would satisfy

    B <= (I ω0²)/2 + W.

Consequently the strict opposite inequality is sufficient for retention.
This uses a whole between-ball energy balance, not agreement on first
impact impulses. A spring, stored elastic energy, moving stop, helper
collision or recontact needs to be included in W or the energy ledger.
One cannot assume zero work merely because a marble center crossed an
exit plane. At equality the rocker may reach upright (no strict safe
margin); an arbitrary positive work budget can defeat a stationary
state. Those distinct counterexamples are checked in Lean.

## Source-derived arithmetic, not a stock measurement

The unchanged proposed t-gate mechanism has 1 g total mass: 0.2 g
horizontal cuboid 90×4×44 mm centered at the hinge, 0.8 g vertical
cuboid 4×25×44 mm with center 12.5 mm above the pin, at unit scale.
Assuming uniform density within each piece, the parallel-axis
calculation gives I=3.03×10⁻⁷ kg m² and d=10 mm. Use the explicit
nominal values g=9.81 m/s² and |θ| between 0.35 and 0.4 rad.
Cosine decreases on this magnitude interval. For x in [0,0.4],
the alternating cosine series yields

    x²/2 − x⁴/24 ≤ 1−cos x ≤ x²/2−x⁴/24+x⁶/720.

This is the analytic bound, not a mechanized real-analysis theorem.
Exact rational arithmetic in derive.py bounds B at 0.35 rad by
5947.286953125–5947.537416816406 nJ. At the 0.4 rad stop it lies
in 7743.36–7743.91808 nJ. At |ω|≤6 rad/s, K≤5454 nJ.
Thus integer rounded bounds B≥5947 nJ, K≤5454 nJ and W≤492 nJ
suffice for strict safety. This rectangle is an entry into an energy
sublevel set, not necessarily invariant in angle and speed separately.
Under measured intervals, always use lower mass/COM-height/angle
bounds and upper inertia/speed/work bounds, including sensor error.
No real piece has been qualified by these numbers.

## Lean and physical follow-up

Retention.lean checks a reusable abstract barrier condition with an
explicit upright crossing witness for every wrong-side reachable state;
a discrete pose sequence alone cannot establish this witness. It checks
the conservative integer arithmetic, equality and work counterexamples.
The analytical cosine bound, continuous crossing property, actual
contact isolation and hinge energy law are still proof obligations.
No new simulated or hardware trials in this step.

A separate empty-hinge bench protocol should record actual mass and
inertia, center-of-mass offset, hinge/stop behavior, both sides, genuine
capture frame timestamps, and verify passive/no-positive-work limits.
Before any claimed readiness, bound the next inlet's angular and speed
admission separately. Damping or contraction across rebounds can give a
ready-time estimate only if acceleration toward the stop and rebound
contraction are independently bounded; zero observed motion at one
sample does not prove future readiness. Reuse the existing full
clearance and measurement plan, not just center-clearance timing.

Run:

    python derive.py /path/to/pinned/umc > /tmp/retention-derivation.json
    cmp derivation.json /tmp/retention-derivation.json
    lean -DwarningAsError=true Retention.lean
    sha256sum -c SHA256SUMS

Ten named theorems, no sorry/custom axioms, standalone Lean 4.24.0.
