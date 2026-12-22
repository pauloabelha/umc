# Is rod-cut opening an assembly-time artifact?

Compare the existing seat fixture initialized at 0 rad to the same
fixture assembled at 0.04 rad (2.292°). Keep the same stops, gravity,
friction, declared return force, pad height path, and all six immutable
solid/pad/rod pass conditions. Apply no reset, constraint or torque
after initial placement other than the existing physical joints and
forces. Run both starts for all three conditions at 960 and 1920 Hz.

Before stepping, require a positive side-weight/seat gap at the clear
pose. Since only x-overlapping pairs at that location can contact, use
z separation for weight and support arm and y separation for the shaft.
Put the arm/weight on the tilted blade, and initialize the carriage
and rod at input(q)/crank(q). Keep guide, limit and pad datums at q=0;
use the unrotated crank anchor in the blade's local coordinates.
Record the peak seat/weight impulse and blade angle over the first
0.2 seconds, alongside the all-cycle contract. Identify the peak
away-stroke after the usual settling cycle with its time, seat impulse,
and time since the most recent seat impulse.

The overlap hypothesis predicts the clear rod cuts stay within 5°,
with first-0.2-s seat impulse ≤10% of the matched old rod cuts, while
both old rod cuts exceed 5°. This attribution diagnostic is separate
from acceptance: all six clear-start dry cases, including intact
away-stroke ≤0.25 mm, must pass before marble trials. Never adjust a
threshold based on the outcome.
