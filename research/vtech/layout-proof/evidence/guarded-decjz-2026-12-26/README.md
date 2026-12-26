# Four-switch guarded decrement: the fourth rung

**L2 exact ideal UMC, L1 conditional VTech-Net. L0 stock qualification open.**
This is a finite, two-bit register. INC wraps modulo four; DECJZ
decrements a positive value and returns Normally, or preserves zero and
exits via Zero. Unlike the previous three-switch design, the underflow
is repaired inside the circuit, not by a caller or renderer.

Four shared switches A,B,C,D; fixed geometry; two data poses (A high,
B low), two transient poses (C,D). A and B are ordinary binary digits, and C,D start and finish 0.
The trace order is D C B A (site A is the least significant physical
index but the high *logical* bit), so logical 0,1,2,3 are represented
by physical integers 0,2,1,3 respectively.

| Component | Branch new 0 | Branch new 1 | Blind |
| --- | --- | --- | --- |
| A | C.Branch | B.Branch | Zero |
| B | C.Blind | D.Branch | Normal |
| C | D.Blind | A.Branch | D.Branch |
| D | A.Blind | C.Branch | Normal |

INC enters A.Branch; DECJZ enters B.Branch. The fixed course-engine
array is [4,2,-3,5,6,-2,7,0,6,1,4,-2]. No external repair or bit reset.

| Input | INC (output, visits) | DECJZ (output, exit, visits) |
| --- | --- | --- |
| 0 | 1, 7 | 0, Zero, 8 |
| 1 | 2, 6 | 0, Normal, 5 |
| 2 | 3, 7 | 1, Normal, 6 |
| 3 | 0, 10 | 2, Normal, 5 |

**Follow DECJZ of zero:** read poses in D C B A (A high, B low).
The marble enters B.Branch; intermediate poses and ports:
0000 -> 0010 (D.Branch) -> 1010 (C.Branch) -> 1110 (A.Branch)
-> 1111 (B.Branch) -> 1101 (C.Blind) -> 1001 (D.Branch)
-> 0001 (A.Blind) -> 0000 (Zero). Every change is a single addressed
switch. The last traversal restores A and reports zero. Both auxiliary
poses are restored at all public exits. Compare DECJZ of one: it also
ends in 0000, but exits Normally. The distinction is therefore in the
path, not in the number left in memory. Disconnecting A.Blind from Zero
and wiring it to Normal makes the counter preserve zero but fail to branch.

The exact eight-case theorem is kernel checked in Guarded.lean with
standard Lean axioms only. It proves both the exit and the complete
four-pose state, not just arithmetic. The same starting invariant applies
after every request, so the contract composes by induction for arbitrary
request words. The native replay uses the pinned existing engine, 102
schedule policies and every word length one through four from every
number. It retains bits, helper phases and contact debt on normal reentry;
it stops at Zero because the current externalLaunch API accepts only a
normal terminal. 12,240 native runs, 33,864 completed requests, 225,828
ideal crossings, 983,116 native contacts plus 11,180 outstanding,
4,488 Zero terminal endings. This is model replay, not physical testing.

The previous exhaustive screen in ../one-wrap-flag-2026-12-26 excludes
all one-, two- and three-switch fixed graphs with this interface, including
relational encodings and arbitrary feedback. Combining that computational
lower bound with this Lean-checked upper bound establishes four as the
finite-search minimum in the specified model. The lower bound remains
computational, not kernel proved. The new search is a bounded randomized
ordering of partial wire assignments, checking explicit request traces
with repeat detection and distinct stable encodings. It found a positive
witness; it does NOT prove any further lower bound. INC wraps at 3, so
this is not an unbounded Minsky register or the full universal-machine
proof. There is no stock part, placement, physical or timing qualification
claim. The upper bound is separate from the four-switch paired construction
reporting both modular wraps.

Reproduce with Lean 4.24.0, Node, and an optimizing C++17 compiler:
```sh
lean -DwarningAsError=true Guarded.lean
c++ -std=c++17 -O3 search.cpp -o /tmp/umc-guarded
/tmp/umc-guarded
node verify.mjs
sha256sum -c SHA256SUMS
```
