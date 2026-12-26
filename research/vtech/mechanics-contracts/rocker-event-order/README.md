# One logical event, several mechanical histories

A useful abstraction is emerging from the failure of timestep convergence:
the **first-occurrence order of boundary-relevant events**, not the sign of
one sampled angular velocity. In the 72 saved model histories the observed
event words have precisely these three shapes:

```
                 ┌─ departure ─ board ─┐
first divider ───┼─ board ─ departure ─┼── zero crossing ─ exit ─ [ready]
                 └─ both in same tick ─┘
```

Counts: 61 departure first, five board first, six same tick. Here
"departure" means the first pose deviation above 0.01 rad; "board" and
"divider" mean first strictly positive stored normal impulse for that
collider. The words record first occurrences only, not all impacts or
the intervening motion. Same sampled tick is not proof of simultaneous
physical contact. The zero crossing is the first observed sign change of
the rotor pose. Exit is the original source observer, whose outlet
detector name is not the new physical pose bit.

The raw histories stop at exit. **All 72 are accepted exit prefixes;
zero are complete readiness receipts.** Do not splice the readiness
suffixes from the earlier separate 100-run experiment onto them.

RockerEventOrder.lean gives a finite transition monitor and independently
stated three-word suffix language. Lean 4.24 checks:
- run_iff_suffix: arbitrary suffixes accepted iff in the declared language.
- accepts_three_orders: the three permitted complete words and no others.
- run_append: sequential folds compose.
- exit_prefixes: all three forms end at afterExit.
- cannot_count_exit_as_ready: exit prefix cannot be a completion.

Five declarations audit only propext or no axioms. The monitor verifies
the **candidate projected language**, not that nature or even the solver
always obeys it. It cannot authenticate an invented readiness event.
Timing, physical measurement uncertainty and true progress remain separate.

verify.py reads all 72 raw receipts from their original paths and pins their
uncompressed SHA-256. It independently calculates the event order and
checks outlet and final pose using the existing diagnostic threshold.
Every omitted or repeated event, premature zero or readiness label, wrong
outlet and wrong final pose is rejected: 996 synthetic negative controls.
A synthetic appended readiness label is only a grammar unit test, never
counted as a real outcome. A real trace outside this candidate language is
an important counterexample, not something to discard. The internal event
sequence is a diagnostic refinement target; at the L1 boundary we require
correct next pose, exit and ready envelope, not any arbitrary sequence
unless mechanical reasoning actually establishes that sequence.

Next: [physical qualification protocol](MEASUREMENT-PLAN.md).
