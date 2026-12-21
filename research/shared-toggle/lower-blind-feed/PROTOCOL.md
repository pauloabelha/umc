# Can the vertical feed start lower?

The prior [Z→Y head audit](../one-arm-head-audit/) ruled out the original
fixed-height passive handoff. Before designing a lowered Y station,
screen how much of the original 0.260 m release height is actually needed.

Pin the original three-station Rapier fixture to main commit
`b3cedc2ab8b4e445432c2450eff29bd9556c1db4`. Use standalone drops into Z.B,
whose geometry is the same as Y.B. Preserve all receiver locations,
centering, material, radius, gravity, angles, timing and aperture checks.
Z starts in each of its two detents. Vary only B release height,
from rest: 0.120, 0.150, 0.180, 0.210, 0.240 and 0.260 m at 960 and
1920 Hz. The highest is the replication control. Cut Z.Long on the
positive detent for all heights; cut must send the ball to Short with
the same single flip to count as a discriminating witness.

Use the original thresholds: exactly one early arm crossing, then one
common receiver for a negative start or Long for a positive start (Short
under cut), positive outlet speed, one Z flip, no X/Y flips and all final
detents settled by 2 seconds; outlet no later than 1.75 seconds. Report
all runs and the lowest height passing all six cases, not an inferred
threshold. No new contacts or directed velocities are added. A staged
drop cannot qualify the interstation seam or reset. Geometry is the UMC
collision surrogate, not a stock VTech claim.
