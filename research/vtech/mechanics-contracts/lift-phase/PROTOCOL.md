# Powered lift: phase coverage and energy accounting

Question: does the existing approximate ferry wheel's physical model
accept the same nominal bench release at different rotor phases? The
semantic leaf is unconditional transport. A bounded sample with even one
failed release falsifies that unconditional contract for this sample
domain. Successful samples do not certify arbitrary phase or stock fit.

Use the original VTech-branch source ferry, catalog, and physical backend,
unmodified. Check every statically imported local dependency against the
pinned VTech commit 4fac0cf3. Rapier 0.20.0. Start the empty mechanism;
advance by k×1.125 seconds for k=0..7 (samples spanning rotor revolution
and its eight pocket-relative phases). Insert exactly the catalog's
nominal single marble, once, at its catalog launch position and velocity.
Reset observer time only; no moving body is reset after release. Run the
source outlet observer at 240 and 480 Hz until its terminal result, with
20 seconds as the source timeout. Archive all sixteen trajectories at
10 Hz plus exact initial and terminal samples. No reroll, no steering,
no changing friction or geometry. A terminal escape/timeout is a failure,
not evidence of a physically qualified envelope. Comparison of outcomes
between step sizes is a sensitivity check, not numerical convergence.

Measure height and translational kinetic-energy changes from observed
marble samples; do not claim they equal drive work. The actual motor is
modeled by prescribed kinematic rotation independent of contact torque,
not battery/current/efficiency or even reaction torque. The modeled
60 mm port rise for a nominal 5 g marble gives a gravitational energy
difference of 2.943 mJ at equal inlet/outlet center offsets; angular,
kinetic, elastic and other energy exchanges and friction need independent
bounds. That is not a measured energy or a universal per-contact bound.
