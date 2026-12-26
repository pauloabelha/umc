# Relative contact windows for the proposed rocker model

This experiment refines the two-ball timing observation at the actual
rocker contact-pair interface. It is not new geometry or stock hardware
qualification. Read frozen CONTACT-PROTOCOL.md. Reproduce from the
isolated original rocker archive with the angular-velocity observer
(see sibling rocker-readiness/ source.sha256, instrument.py), copy
dual-release/dual-receipt.json to baseline.json, run instrument_contacts.py
then node contacts.mjs. The additional code merely reads Rapier manifolds;
it does not steer or alter colliders, settings or time. Compare the
receipt with the stored baseline using verify.py. 36/36 exact agreement
on exit events, positions, tick numbers, hinge state, final pose and
minimum separation. Both balls stay in the same world.

**Results (model, sampled 1/960 s ticks):**
- Every ball has a nonempty rocker solver-contact window. Across all 72
  relative windows (from each ball's own release), ticks lie in [496,669]
  = 516.667..696.875 ms. All 36 pairs' intervals are ordered and disjoint.
- Earliest next contact minus last previous contact: 123..646 ticks
  = 128.125..672.917 ms. At 300ms release spacing, 123..166 ticks.
- No sampled solver-active ball-ball contact, and none of the recorded
  positive normal impulses lie outside their corresponding solver-active
  ticks. Solver records may include predictive contacts, and sampled
  observation may miss CCD/substep interaction. This does not prove
  continuous noninteraction or physical separation, readiness, or safety.
- Example: first ball contact ticks 498..637, first logical exit 712;
  second release 288, contact ticks 786..927. A release may precede
  first exit while contacts remain serial.

**Lean 4.24.0, warningAsError:** ordered, separated_by,
conditional_gap, conditional_margin, launch_before_exit_example.
These prove pure window arithmetic and a concrete numeric witness; only
standard axioms, zero sorry/custom axioms. The sample-derived envelope,
IF independently established as a robust physical contract, gives
sufficient strict contact ordering for release gaps >=174 ticks.
This is NOT an admitted or guaranteed safe release spacing. Actual test
cases below 300ms were rejected for overlapping insertion in the
preceding experiment. The contact model can be sensitive to simultaneous
release and interaction; sampled bounds do not generalize by themselves.
No claim to have solved non-smooth dynamics. The current reusable idea:
contract timing at an interaction boundary relative to a source release,
with independent admissibility, isolation, geometric capture and readiness
obligations. Next: validate source feeder geometry and derive a nonempty
robust envelope or expose a failure; preserve negative controls.
