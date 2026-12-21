# Frozen sorter fault screen

Source: the eight material/site entries in the fixed one-helper relay in
[After Left Comes Right](https://github.com/pauloabelha/umc/tree/b3cedc2ab8b4e445432c2450eff29bd9556c1db4/research/shared-toggle/relay).
For each entry, test a permanently blocked route and routing the marble
to the other material's destination at that site. No analog timing,
physics, reset or probability inference. Enumerate both initial tilts,
starting with the helper home, and all S/T words of length one to four.
Within a word allow every order of enabled events, with no helper reset
between calls. Compare two oracles: (i) exit of the *control* marble only;
(ii) also flag helper escape and a wrong bit or nonreturnable helper at
a completed call. A stalled call fails both oracles. A word detects a
fault only if every admissible schedule fails. Report shortest detecting
word per fault and the fewest total calls in a suite covering all faults
from reproducibly prepared starts. Preserve undetected cases. Never
interpret a shortest discrete witness as reliability in a real stock build.

## Result

All 60 intact word/start combinations admit a nominal pass. All 16 single
faults have a detecting test within four calls, for either oracle. From
either initial bit, **T S S T** detects every fault solely from the
traveling marble's exits and completion. It is the only four-call word
with that property at either start. The minimum total is four calls even
with the fuller oracle (one optimum is S at each starting bit plus T T).

The helper being sent from A's sorter directly to B gives the shortest
useful illustration. From next-exit bit 0, it permits
`AA0 → aa0 → aB0 → BB0 → bb0 → bA0 → 2A0`: the control exits Through
and the helper returns, but the bit is still 0. Directly observing the
lever catches this after T; using exits alone requires T S. Watching only
that first Through would give a false pass.

The initial recursive search reached a genuine model cycle in faulty
wiring and hit the stack limit. The checked implementation searches a
finite graph of (call index, positions, bit), so it terminates without
assuming faulty networks progress. It seeks any passing schedule; the
absence of such a path means every schedule fails, including schedules
that never deliver. Counts apply only to permanent single-site faults
and this ideal fixed wiring, not intermittent errors or material
identification ambiguity. For a real build, record the two individual
marbles and the lever tilt even when the control outlet is as expected.

Reproduce: `python3 screen.py | diff -u receipt.json -`.
