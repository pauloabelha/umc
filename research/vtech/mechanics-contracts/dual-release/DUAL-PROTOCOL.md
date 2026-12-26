# Two-marble timing diagnostic, frozen before execution
Same nominal proposed rocker, source and read-only instrumentation as the
single-marble test. No physical return or timing controller is implied:
two distinct external releases at the same original inlet pose, with no
mechanism reset or alteration. Both balls remain in the world after exiting.
Use exact 1/960 s steps. Delays 48,96,144,192,240,288,384,480,576,672,768
ticks (50–800 ms). Three offsets for both inlet positions (0, +/-2 mm), two
initial rocker poses. No overlapping insertion: if the first center at
second release is less than 22 mm away from launch center, reject that
case as inadmissible (do not insert). Report these separately. For every
admitted case, both must cross their correct opposite exits in input order
within 2.5 s of initial release and final pose must return to initial
orientation, within .01 rad, omega <= .05 rad/s for the last 48 ticks.
Record all faults and minimum sampled intermarble separation. At second
release record the first ball position, hinge pose/velocity, and whether
the first center has crossed its output plane / one radius beyond plane.
No claim of continuous collision avoidance, monotonicity, minimal safe
spacing, actual stock timing, physical qualification or arbitrary inlet
states from a finite set of sampled cases. No retry/tuning of thresholds.
