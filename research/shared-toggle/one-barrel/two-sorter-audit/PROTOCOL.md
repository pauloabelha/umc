# Two sorters with a retained rendezvous skeleton

The direct-read lower bound does not cover a stateful decoder downstream of
a shared sorter. Search a different, explicit family without assuming that
each data arm has its own sorter. Retain the successful two-meeting skeleton:
B releases both marbles to X; X sends control to C and helper to H;
C alternates B / exit 2; H alternates D / B. D is the retained data lever.
A second sorter Y has arbitrary material-dependent destinations. Add k
ordinary alternating levers P1,...,Pk. Independently vary both outlets of D,
Y and each P over every component and terminal (including self loops).
External S enters D; T enters B. All auxiliary bits initially zero
(swapping the named outlets covers independent initial orientations).
Both data values must work. Counts: (9+k)^(4+2k), k=0,1,2.

At each active step both possible enabled single contacts are admissible;
a double-loaded barrel has only a joint release. Stop at the first control
exit; reject any helper terminal, wrong control exit, data crossing by the
wrong marble, or more than one data crossing. S must report the old D bit,
T must exit 2, and each must complement D exactly once. No prescribed tip
count, step bound, or auxiliary return state. All possible boundary states,
including every idle helper prefix, are closed under S, T and idle progress.
Idle may not change D or escape; it must eventually reach B. Detect a
repeated full state on an active DFS path as an infinite allowed schedule.
A finite number of reachable states implies the check is exhaustive for
each wiring. No fairness proviso, no physical claim.

First screen both fresh S calls. If they pass, screen both fresh T calls.
If all pass, close the boundary graph. A rejected fresh call is a necessary
counterexample to arbitrary reuse. Keep counts at each stage and all survivors.
Reproduce deterministically; for any survivors replay with an independent
Python transition executor and full boundary closure. For a negative result
independently reproduce at least k=0,1, and sampled k=2 candidates. This is a
restricted architecture experiment, not a global two-sorter impossibility
or a Lean certificate.
