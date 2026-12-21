# Isolate gate spring against intact mass, geometry and preload

This is a diagnostic, not an accepted springless gate. Compare unchanged
gate spring to a cut that removes only its torque while leaving hinge,
gate mass, gravity, rod, housing, follower preload and actual pad
contact intact. Compare at both 960 and 1920 Hz. To avoid confusing
transient forces for static loads, start from 15 mm pad lift and move
through nominal positions for 0°, 25°, 50°, 75°, and the original bottom
pose (80° plus 0.1 mm drive). The angle is not prescribed; derive all
targets from existing crank geometry, measure actual gate angle. For
each of five plateaus, ramp in 0.6 s, settle for 0.5 s, then average
angle, step-normal impulse × integration rate, spring force and signed
gap at coincident samples in the final 0.3 s. Report max bearing error
and within-window angular spread; no division by spring command angle.

Also run the spring cut on the unchanged dynamic profile and report
all original solid gates. This is not a replacement for either pad or
rod cut. Evaluate the hypothesis narrowly: at the original bottom
position, removing gate torque should lower mean reaction by at least
10 mN and absolute worst hold overlap by at least 0.25 mm at both
rates. A smaller effect falsifies this explanation for the observed
scale. Regardless of result, no marble or change to the accepted pad
and reset/hold requirements. A force expressed from simulation impulses
is not a manufactured mechanism force measurement.
