# Exhaustive six-site direct-read room, not a local mutation screen

Freeze before executing. Same ideal first-exit model as replay.py:
one barrel B releases both materials to one fixed destination, data
lever D alternates between L and R, direct-read material sorters L/R
send control to exits 0/1, and third material sorter X has two fixed
material-dependent destinations. One extra material-blind alternating
lever P. External exits 0,1,2. Independently vary every remaining
outlet B, X(control), X(helper), L(helper), R(helper), P(0), P(1)
over all nine sites/exits, including self loops and terminal edges.
No pruning by expected behavior or proximity to the incumbent.
9^7 = 4,782,969 exact wirings.

Entry T is B with a resident helper at B. Both starting data bits,
P initially zero (swapping the two named P outlets covers initial one,
assuming the phase initialization is independent of the data bit).
All single local contacts are admissible, and a double-loaded barrel
has a single mandatory joint release. Stop at the first exit. State
contains both locations and both bits, not the expected answer.

Primary necessary test, deliberately WEAKER than incumbent:
every possible T prefix avoids control contact at D and helper loss;
every maximal execution is finite and exits control at 2 with the
data bit complemented. No prescribed number of tips, no upper bound
on contacts, no cap on number of helper data contacts, no required
retained phase or helper position at completion. Any repeated state
along a path is an admissible infinite scheduler (no fairness
assumption, matching earlier proof). A terminal with wrong data,
wrong exit, deadlock, or any forbidden contact rejects. This is
necessary for the previous arbitrary-schedule two-meeting contract;
a passing candidate would not by itself realize S/T.

If any wirings survive, report them as weak T survivors only, then
apply the previous exact contract (including S, idle, arbitrary
reuse, exactly two tips and one helper data event) with D/B entries.
No weakening after seeing results. Cross-check the primary search
with a separate implementation that first follows two deterministic
priority schedules and then uses a reachable graph and sink
elimination. Save both executable code, complete per-wiring
accept/reject classifications, summary and reproducibility hashes.
Negative result would exclude all six-site direct-read rooms in
this precise normal form, not other primitive semantics or a
physical realization. It is an exhaustive executable result, not
a Lean theorem.
