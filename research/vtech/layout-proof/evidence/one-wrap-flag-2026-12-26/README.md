# One wrap report: the missing middle rung

**L2 ideal fixed-wire UMC and L1 conditional VTech-Net only.** This is a
follow-up to the two-switch modulo-four circuit and the four-switch
two-report circuit. It neither qualifies stock parts nor changes the
booklet or the universality theorem.

A register stores a number 0..3 and exposes INC and DEC entry ports.
Three different interfaces matter:

1. Both operations wrap modulo four, always returning normally.
2. Both operations wrap; DEC additionally reports *old* zero (underflow).
3. Both report their own distinct wrap conditions.

The checked finite-search minima within the ideal two-inlet, three-outlet
shared-switch model are respectively 2, 3, and 4. The first and second
positive constructions have kernel-checked finite execution contracts;
the third is the existing paired-switch construction. The finite-search
lower bounds for the second and third are computational, not Lean theorems.

## Literal three-switch witness

At the public boundary, A and B encode the same low bit and C stores the
high bit. Encode logical 0,1,2,3 in physical CBA order as 000,011,100,111.

| Component | Branch new 0 | Branch new 1 | Blind |
| --- | --- | --- | --- |
| A | B.Branch | B.Blind | B.Branch |
| B | C.Blind | Underflow | Normal |
| C | A.Branch | A.Blind | Normal |

INC enters A.Branch. DEC enters C.Branch. Fixed wire array in the
course engine is [2,3,2,5,-3,-2,0,1,-2]. No changes to wiring, data, or
mode between internal crossings other than the local switch rule.

- DEC of 000: C.Branch → A.Blind → B.Branch. The successive poses
  are 100,101,111. Underflow is selected; result is 3.
- DEC of 011: C.Branch → A.Blind → B.Branch → C.Blind.
  The poses are 111,110,100,000. Normal is selected; result is 0.

Both paths change the same stored number. The extra outlet identifies
the old-zero case, *not* the case of becoming zero. By exchanging operation
names and decoding x as 3-x, this also supplies the symmetric one-flag
positive-overflow interface.

`OneFlag.exact` proves all eight input/request cases on the literal graph;
`underflow_not_guarded` and `becoming_zero_is_normal` explicitly separate
the two zero cases. Standard axioms only; no sorry, custom axiom or
native_decide. The independent course-engine replay checks pinned engine
blobs, all states and all request words of length one through four,
stopping a word on its first flagged exit because the externalLaunch API
only admits a normal exit. No state reset during normal reentry.
12,240 runs over 102 scheduler policies, 33,864 completed requests,
100,572 ideal crossings, 577,489 native contacts + 10,235 outstanding.
4,488 flagged word endings. Negative control rewires B.Branch 1 to Normal:
arithmetic still wraps but the visible flag is lost, which fails the
interface.

## Finite exhaustive lower bounds

There are (2N+2)^(3N) fixed wiring tables for N ideal shared switches and
two terminal labels. Interior configurations include the cursor and all
N bits. Repeating a configuration before a terminal means nontermination.
Every nonempty closed reusable representation has a recurrent INC cycle,
with period a positive multiple of four, all Normal exits. Choose a
zero-labeled member of the cycle and propagate every reachable logical
label under both requests, rejecting any wrong output or conflicting label.
The procedure allows multiple encodings per value, arbitrary feedback and
variable traversal lengths; it fixes the INC site to zero by renaming
identical physical sites, checking both ports and every other DEC port.
Merging separate ordinary INC/DEC exits can only weaken the requirement.
No external memory or timing channels are modeled.

| N | Fixed tables | Both outputs present | Viable INC seeds | Candidate DEC entries | Modular with flag | Guarded DECJZ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 64 | 18 | 0 | 0 | 0 | 0 |
| 2 | 46656 | 19502 | 848 | 2544 | 0 | 0 |
| 3 | 134217728 | 63588210 | 10176768 | 50883840 | 96 | 0 |

The numbers are labeled interfaces, not isomorphism classes. This
separate implementation independently checks the whole table space and
allows relational boundary encodings (not just 24 bijections at N=2).
The previous two-report screen searched a different interface and retains
its own scope.

**A flagged modular DEC is not DECJZ.** True DECJZ leaves 0 unchanged
at its Zero exit. It maps positive 1,2,3 to 0,1,2 with Normal exit.
The last column checks this stronger behavior with unflagged INC and finds
no implementation on at most three ideal shared switches. No four-switch
true-DECJZ upper bound is established by this experiment; do not infer one
from the four-switch modular two-report upper bound. No unbounded-memory
or stock-mechanics claim follows from these finite results.

Reproduce with Lean 4.24.0, Node and C++17 from this directory:

```sh
lean OneFlag.lean
c++ -std=c++17 -O3 exhaustive.cpp -o /tmp/umc-one-flag
/tmp/umc-one-flag
node verify.mjs
sha256sum -c SHA256SUMS
```
