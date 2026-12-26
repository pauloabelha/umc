# Seam longitudinal impulse-budget diagnostic

Repeat exactly the 20 connected fixture trials, same source, geometry,
timesteps, launch and stopping rules. All earlier raw state and
aggregate contact records must match exactly after adding read-only
manifold normal and impulse accounting. For the interval after the
first earlier-corridor sample and through the bare-fixture guard,
extract only new contact observations (normal x coordinate, normal
impulse and both tangent coordinate impulses). Preserve the original
receipt SHA; do not duplicate all old state data in the archive.

For each step use a conservative absolute longitudinal impulse bound
sum(|n_x| |J_n| + |J_t1| + |J_t2|). This presumes an orthonormal
tangent basis and that the manifold's stored impulse values account
for actual horizontal impulses, which is **not established** for
the numerical solver. Gravity's x component is zero. Compare this
bound over the observed seam window with initial outward momentum
m v_x (mass 0.005 kg). If the bound is strictly smaller, a conditional
momentum-budget invariant could exclude reversal over any prefix.
If it is larger, this argument is inconclusive, not failure of the
actual run. Report observed simultaneous contacts and differences;
do not splice independent fixture traces. No physical claim or tuning.
