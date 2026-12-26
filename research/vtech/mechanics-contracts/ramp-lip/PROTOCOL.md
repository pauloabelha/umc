# Frozen ramp lip/contact-transfer experiment
Extend the preceding ideal rolling face proof to the **lip**, not beyond it.
Use its exact same candidate box and nominal geometry. Analytically compute
the sphere-center location when tangent foot reaches the top-face edge;
prove conservative other-body vertical/z/x clearance to that event, with
ideal fixed hinge and no-slip model, positive travel bounds. No assertion
that reaching the edge immediately loses contact: a rounded sphere can
contact the edge even after its tangent foot passes it.

Re-run the same 42 independent launch cases with an observer-only body-map
and Rapier solver-contact queries (all original colliders retained). Record
first sampled tangent projection past lip, last active inlet-floor solver
contact before first rocker contact, all intervening body-contact ticks,
first rocker solver-contact tick and position/velocity/spin/hinge, first
logical exit, final pose. Compare each lip time to its analytic prediction
within 2 ms and tangential speed within 5 mm/s, using the same thresholds
as preceding interior-plane comparison. Test the tempting shortcut
"lip crossing implies immediate flight" using observed difference between
lip and last floor solver contact, with tolerance two ticks; explicitly
reject if even one later contact persists beyond that. If a strictly
contact-free sampled interval occurs after last floor-contact and before
first rocker contact, compare trajectory from the last floor sample to
subsequent samples with simple gravity-only ballistic motion; frozen
0.5 mm position and 5 mm/s velocity-error limits. Record any failures
and other-body contacts without tuning. Solver contacts are sampled and
can be predictive, not verified continuous physics; no numerical result
qualifies hardware, arbitrary manufacture radius, or a full transition.
