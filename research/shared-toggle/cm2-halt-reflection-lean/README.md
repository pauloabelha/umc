# Which marble-board halts are real CM2 halts?

The [earlier refinement](../cm2-refinement-lean/README.md) starts with an
arithmetic run and realizes it on a sufficiently wide ideal board. This
proof starts with the opposite piece of evidence: an observed board halt
after an arbitrary finite number of ticks. It reconstructs the source run;
it does not take that run as input.

At each boundary, there are three possibilities:

1. **No source instruction.** The numbered address is absent. The board
   is already at halt, and any positive remaining tick budget is impossible:
   the halt terminal has no outgoing edge.
2. **A source instruction whose result fits.** Its literal component traversal
   reaches the correct next checkpoint. The observed halt cannot occur partway
   through it, because a halt there would be an earlier public checkpoint.
   Deterministic execution then removes exactly this segment from the budget.
3. **A source instruction whose result does not fit.** This must be increment
   of an already full bank. The literal traversal reaches capacity, not halt.
   That terminal has no outgoing edge either.

Strong induction on the remaining tick budget proves that these cases exhaust
every observed halt from a properly represented startup. Decoding the two
latched words at the end recovers both arithmetic outputs. No observer or
numeric decoding participates in the board's execution.

`familyHaltIff` combines the two directions. For each finite CM2 program,
arithmetic input and output pair, there is a halting arithmetic trace returning
that pair **if and only if** some adequately initialized finite ideal board
halts and decodes to it. Width is existential; the theorem does not compute
a sufficient width before the run and does not make any single finite board
universal. `ReflectionWitness.lean` starts with the observed 406-tick
`aaB` run and recovers its arithmetic result (0,1); it also rules out halt
for a full one-bit increment at every budget.

The theorem only concerns the given deterministic ideal dispatcher. Its
modeled broken terminal is distinct and irreversible, like capacity. It
does not model arbitrary cuts, failed latches, sensor errors or collisions,
and it neither embeds the wiring in a 3-D lattice nor supplies a compiler
from a universal reference machine.

Run `lake build` with pinned Lean 4.24.0. `build.log` records the clean build
and axiom audits.
