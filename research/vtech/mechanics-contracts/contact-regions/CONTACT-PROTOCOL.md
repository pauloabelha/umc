# Contact-region diagnostic: frozen protocol
The previous 36 admitted two-ball cases are the fixed test set (delays
300,400,500,600,700,800 ms; offsets 0, +/-2 mm; both initial poses).
Re-run unchanged dynamics with a **read-only** observer of Rapier contact
manifolds each step, recording active solver contact counts and summed
absolute normal impulse for each pair: first ball/rocker, second
ball/rocker, ball/ball. A solver contact is a narrow-phase solver record,
not necessarily exact physical touching: speculative contact and CCD
may evade this sampled interpretation. No inference of universal geometry
or causal independence from disjoint sampled sets. Every run must match
the previous exit identity, tick, port, and endpoint pose exactly; otherwise
the instrument is rejected. Record first/last solver-contact ticks,
concurrent occupancy of the rocker contact region and minimum separation
of the two contact windows; record ball-ball solver-contact ticks too.
Test whether the admitted model runs serialize rocker contact even when
release events overlap. Report actual values including counterexamples.
Do not change time step, launch assumptions, parameters or thresholds.
