# Frozen inlet impact-to-rolling model test
Use the previous exact nominal geometry and certified free-flight envelope
x86..94 y72..74 z4..6 mm, r10.9..11.1 mm. Isolated solid sphere at rest,
exact single-point Newton zero-restitution impact, Coulomb max-dissipation
impulse, then persistent no-slip rolling on the same rigid top face with
no rolling resistance. Friction premise effective mu >=2/91; nominal
source simulator floor .2 + ball 0 combine via average .1; verify
descriptor defaults, not physical friction measurements. No bounce,
compliance, nonunique contacts, manufactured tolerances, multiple balls,
or stock qualification inferred. Target z=50 mm is an interior observation
plane, NOT an actual port. Analytically prove first passage at this plane
before other solids, positive rolling speed, and total time and speed/spin
envelopes. Reject mu=0 as not meeting rolling premise.
Independent solver comparison: original nominal five lateral offsets, two
poses, plus all 16 corners of the four-coordinate input box (both poses,
32 additional cases). Total 42, unchanged geometry and dynamics. Start
at rest, record first sampled crossing z>=50. Compare against analytic
prediction for that individual input, including initial free-fall.
Predetermined pointwise tolerances: 2 ms time, 5 mm/s tangential speed,
5 mm/s slip speed, 0.2 mm plane-normal center error. All cases reported;
if mismatch, reject equivalence to the simplified analytic model at these
tolerances, do not change gate or parameters. No steering, no reset of
mechanism within a run, one sphere per world. Real-valued analytic proof
and exact rational bounds separate from Rapier discrete observations.
