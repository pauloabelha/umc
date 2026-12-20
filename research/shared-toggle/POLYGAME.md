# Fixing the interpreter

A compiler that changes the board for every input is not our target.
Conway's [POLYGAME, Theorem 3 and §10](https://gwern.net/doc/cs/computable/1987-conway.pdf)
gives a way to fix the program: an ordered list of 24 fractions. A
catalogue number c and an argument n are supplied as one integer,
c times 2 raised to 2 raised to n. A designated output for m is
2 raised to 2 raised to m. The fractions remain the same.

[The Lean table](fraction-trial-lean/Polygame.lean) was transcribed from the
printed table, including the consecutive duplicate 37/31. Its
`compiledComputes` theorem preserves and reflects the designated results
through the exact CM2 compiler. The small checked case c=77, n=0
starts at 154 and halts at 2. Two small interpreted empty programs
also exercise the §10 input convention. None is a test of universality.

The [board module](cm2-compiler-bridge-lean/PolygameBoard.lean) proves
`boardComputesIff`: this exact FRACTRAN table gives a designated
result if and only if a sufficiently wide instance of a **single fixed**
ideal dispatcher program halts with that result. `decodeIff` checks
the output is a designated value, not just any power of two or
any stopped register state. The decoder is an external observer.

**Mathematical corollary using Conway's theorem.** For each partial
computable function on natural numbers, choose its Conway catalogue
number. For each input n, initialize the fixed ideal board with the
catalogue code and n, using the formula above. A finite board of
sufficient width gives the designated result m precisely when the
function is defined with output m. Increasing the width changes neither
the program nor previously representable instruction checkpoints.
On an undefined input the statement excludes a *designated result*;
it does not assert that every invalid or undersized run keeps moving.
This is computational universality of the ideal board family with
Conway's published theorem as its source-side premise.

**Lean boundary.** The existence and correctness of catalogue numbers
are not yet re-proved in Lean. `boardCatalogue` has that statement as
an explicit premise, not an axiom. The first checked §10 component is
`Counter.increment`: with the specified side-prime invariant, the
node-31 block reaches node 23 and advances the modular counter by one.
It uses one selection without carry and 2r+3 selections on carry;
the proof checks the first applicable fraction at each local step.
The next checked phases halve the work bitset, test its parity together
with the residue, and either reach dispatch or complete one ordinary
scan. The ordinary scan adds N to the count and restores N and the two
working registers before reading another bit. The routine selects the first eligible bit and distinguishes two outcomes.
An ordinary selection restarts with the quotient; the sentinel clears
scratch and stops at the original power of two. Lean now checks whole
runs against an independent two-phase interpreter from the exact §10
encoding, reflecting first halt and output in both directions. The
general construction of bitsets for arbitrary monotone source lists
and Conway’s preceding program transformation remain open. No fixed physical
layout or hardware claim follows.

## Why this is a proof route, not a kit plan

[The size audit](cm2-size-audit-lean/README.md) counts 23,740 static
control labels and 71,220 linear CM2 instructions for the exact
fixed table. Our current literal caller-tag compiler therefore needs
2,279,052 active leaf mechanisms before the payload banks or any
tracks, lifts or supports are counted. This is a cost of this compiler,
not a lower bound on other universal controllers. It explains why a
mechanically economical construction is still a worthwhile second proof.

The small 154-to-2 run also illustrates a less obvious cost: scratch
register peaks occur while trying fractions that cannot be applied.
Only the selected fractions count as FRACTRAN steps; the counter
implementation must carry both the selected and the rejected trials.
