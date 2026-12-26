# Full swept rocker clearance at recorded exits, without claiming readiness
Use the already frozen 100-readiness receipt, with its t-gate-mechanism
source digest matching the current VTech commit. Compute a conservative
axis-aligned swept x envelope for every hinge angle from the nominal
source cuboids; include the full 11 mm ball radius, not just the center.
Distinguish instantaneous non-contact with the rocker (one part) from
future isolation (all trajectories), clearance of the entire outlet,
and admission of the next marble. At each archived sample test
horizontal separation and the newly proposed retention energy entry
bounds (correct sign, angle magnitude at least 0.35 and at most 0.401,
speed <=6 rad/s). The upper diagnostic bound tolerates 0.001 rad
of numerical error around the nominal stop; monotonic potential on
that range still gives the same lower barrier at 0.35 rad. No numerical
samples may establish a continuous-time or future no-recontact
hypothesis. Report every failed predicate and minimum separation.
The older sampled readiness word is not a full trajectory.
