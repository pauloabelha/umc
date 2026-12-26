# First-exit versus sampled readiness in the proposed rocker model

Scope: VTech-inspired custom T-gate model, not characterized stock part.
Source archive based on bc69da6875481dc371e307dbfd858aba460deb31. All model
source files and package manifests pinned by source.sha256; reproduce in an
isolated copy of that archive by checking these hashes, copying instrument.py
and readiness.mjs, installing exactly the package-lock dependencies, then
running python instrument.py and node readiness.mjs. Only additional state
reads (angular velocities) are inserted by instrument.py. World dynamics,
contact model, geometry and original exit observer are unchanged. Replay
direct per-tick world motion rather than the original session's batch and
latching behavior. Bench releases explicitly reposition and reset the
marble, not the rocker; no lift or autonomous recirculation is asserted.

Frozen PROTOCOL.md defines the candidate predicate before the run. At each
sample after first public exit, require target angle within 0.01 rad, hinge
angular speed <= 0.05 rad/s, and marble center at least one radius beyond
the outlet plane. This is a **plane-clearance criterion**, not full swept
geometry clearance. Record the earliest contiguous sampled suffix persisting
through the half-second post-exit window for at least 48 ticks. Modeling
window and thresholds are diagnostic choices, not certified stock bounds.

100/100 attempted and correct first exits; 0/100 the complete predicate at
first exit, solely because of plane clearance: hinge pose and angular speed
already within diagnostic bounds for all 100. First exit normal clearance
1.006e-6 to 6.237e-4 m (radius 0.011 m); first-exit model times
0.703125–0.773958 s. First-exit hinge pose error 1.075e-8 to 8.308e-7 rad;
maximum exit angular speed 0.010101 rad/s. All 100 met the sampled readiness
predicate with suffix starting 17–23 ticks after first exit (17.708–23.958 ms).
Model exit linear speed magnitude 0.471526–0.619652 m/s and spin magnitude
43.602916–51.007203 rad/s, sample extrema not robust bounds. No continuous
trajectories certified between samples; not every maximal model execution;
not all arbitrary arrival schedules; no stock trial or probability claim.

verify.py independently replays the encoded readiness suffix and
cross-checks sampled raw angles/omega/clearances, case completeness, and
failure classification. It does not certify the integrator or unsampled
raw dynamics. Repeated replay reproduced the aggregate result. Next gate:
construct the actual geometric transport mate and derive a sufficient
arrival separation from validated flow, contacts and full clearance, not
this observed extremum alone. Include calibrated parameter tolerances and
counterexamples with shorter arrival intervals in an actual multi-marble
model. Do not use these numbers as a guaranteed clock rate.
