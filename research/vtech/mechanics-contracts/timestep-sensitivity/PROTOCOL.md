# Frozen timestep sensitivity check
Use the ten nominal releases from the prior impulse study (x=86,88,90,92,94 mm;
y=73 mm, z=5 mm, r=11 mm, both initial poses). Existing 1/960 s observations
are the reference, not a new trial. Independently run 1/480, 1/1920, 1/3840 s
with the same instrumented source, its unchanged collision model and solver
settings, the same two-second horizon and original exit observer. Preserve
every run, including failures and missing milestones. No parameter tuning.
Compare original observer exit correctness and time, first strictly positive
and >1e-8 N s rocker impulse, collider child identity, signed into-stop
normal moment arm, signed angular velocity at that sample, departure from
initial pose by >0.01 rad, first board impulse and zero crossing. Compare
physical times in seconds, not tick counts. Record deviations per release
against the 1/960 reference and between consecutive refinements.
The qualitative sequence (correct exit, first divider, angular direction,
departure before/on/after board) should be resolution-independent before
treating it as a stable model prediction. Monotone timing error reduction
is diagnostic only, not a proof of convergence. This is sensitivity of a
numerical model, not evidence for stock hardware or a certified contact law.
