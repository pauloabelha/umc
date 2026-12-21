# Dry two-pivot linkage

Use one physically interpretable side connecting rod, not a preprogrammed
relationship between gate angle and the tray. Vertical carriage is the
only prescribed input. A revolute bearing at either end of a rigid
rod transmits drive to the same hinged spring gate. Cut disconnects the rod
by removing it; no invisible backup force path. Bearings are Rapier
constraints, not manufacture evidence. The rod is a single off-axis piece
in a side bay. Walls, tray and marble are NOT installed in this bench.

Require monotonic geometric transmission with a certified 5 mm moment
arm lower bound, stroke ≤10 mm, hold margin >0.25 mm, and ≥1 mm between
the side bar's swept X slab and the prior lane's 23 mm half width.
The crank rotates 0–80° with phase −40°. The vertical assembly branch
is chosen by positive square root; the bearing separation in Y is always
greater than 17 mm, avoiding a branch crossover. The physical bearings
and mounts still need a full interference/clearance check.

Under the same solver settings, drive smoothly over a second, hold 0.5 s,
return in a second, rest 0.5 s. Track both pin residuals every step. At
both 960 Hz and 1920 Hz the intact assembly must hold ≥75° over 1.25–1.50 s,
keep each pin residual ≤0.25 mm throughout, stay within 85° throughout,
and reset to ≤5° at 3 s. Cut must remain ≤5° throughout. Record all results.
This dry test prescribes carriage stroke, not gate angle. Success does not
qualify the loaded connection. The prior tray rises 205 mm, whereas this
drive has under 10 mm usable crank travel; a permanently coupled direct
connection cannot work for the whole trajectory. A physical overtravel
stage must be screened before restoring the four original arrivals and
cut controls. Do not clip the commanded tray trajectory in software.
