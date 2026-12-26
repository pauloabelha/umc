# Distinguish entry capture and discharge: observational diagnosis
Run the four frozen contrasting releases: phase 1 at 960 and 1920 Hz,
phase 4 at 3840 and 7680 Hz. These are selected diagnostics, not new
independent nominal or tolerance trials. Build an isolated source copy,
verifying all 30 recursive source files against the prior pin. Add only
observer bookkeeping and read-only contact/pose queries after each step.
Do not alter colliders, solver parameters, release, drive, or observer
termination. Compare exact terminal tick, result, position, velocity and
all old 10 Hz samples plus peak height to the frozen uninstrumented runs.
If differences occur, retain them and do not use the instrumented replay
as evidence of the old run.
Record for every simulated tick the ball position, velocity, angular
velocity, rotor position/rotation, and for each source-identified
contacting child collider, solver-contact count, strictly positive normal
impulse count and sum. Separate floor, rotor pocket wall (child 0..127,
pocket index floor(child/16)), spoke (128..135), and rim (136..183);
do not infer a positive impulse means capture. Report first positive
inlet floor, rotor, pocket, 30 mm and 60 mm height thresholds, and first
positive outlet floor; also report loss of contact and repeated pocket
opportunities. The 30/60 mm height criteria are descriptive thresholds,
not source-defined capture. No claim about physical stock or time
guarantees; no automatic reset or intervention.
