# Frozen rocker readiness diagnostic
Same archive source, original nominal 1g rocker, CPU Rapier 0.20.0 and
1/960 s timestep as original fixture, scale 1. Observation-only additions
read hinge and marble angular velocities. Direct world steps remove the
UI session's frame batching (after crossing it has already stepped to the
end of the frame while the returned snapshot corresponds to the first exit).
Do not reposition mechanism or steer marble. The only intervention is the
explicit bench release of a marble after the observation window. No lift
or physical recirculation is claimed.

Design: five inlet offsets 0, +/-2, +/-4 mm, both initial poses, ten visits
per condition; stop condition on any failure preventing valid reentry.
At first exit record raw pose, angular speed, position, velocity and spin.
Expected pose/outlet derived from pre-release pose and source switch rule.
Observe 480 further steps (=0.5 model seconds) with no intervention.
Candidate READY requires target angle within 0.01 rad, angular speed <=0.05
rad/s, and the marble center beyond the intended output plane by its radius.
Record earliest sampled suffix in which this predicate persists through the
end of the half-second window and lasts at least 48 steps (0.05 s).
If not attained, flag unready; samples are not a proof of all-time invariance
or continuous robustness. Check final readiness before external replay.
Record predicate at first exit separately; report all count and durations.
Observer may label outcomes but not advance marble or repair/correct state.
Thresholds are hypothetical diagnostic design choices, not toy measurements.
