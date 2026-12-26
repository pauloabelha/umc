# Frozen geometric inlet capture certificate
Goal: derive a nontrivial continuous *first contact* envelope for the
actual archived nominal proposed T-gate inlet geometry, not another favorable
solver sample. Candidate analytic launch domain (dimensions in mm for
physical correspondence, not lattice semantics): x in [86,94], y in
[72,74], z in [4,6], radius in [10.9,11.1], initial linear and angular
velocities zero, isolated sphere, either rocker pose in its stop interval.
Gravity 9810 mm/s² vertically downward. Domain contains the original
(90,73,5; radius 11) and earlier x-offset launches. y, z, radius ranges
are hypothetical diagnostic tolerances, not measured manufacturing margins.
Nominal solids only, exact real interpretation of original dimensional
literals; certificate must verify correspondence to source-exported
geometry within a documented numerical tolerance, not claim that float
equality proves real geometry. Require first contact strictly inside
top rectangular face of inlet floor, noninterference with all other bodies
during free flight, and positive bounded fall duration. Negative control:
widen x to 84 mm at radius 11.1 and reject the sufficient wall-clearance
certificate, without claiming an actual collision. A launch at y=70 is
below the analytically predicted contact height and must not be admitted.
No contact-response equation solved, no claim of rolling or full rocker
transition, no physical qualification. Retain failures.
