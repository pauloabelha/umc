# Two-sorter room with stateful decoding: the trap is reuse

A shared sorter might replace the direct-read arm sorters if extra retained
state remembers the old exit. We therefore tested a family outside the
direct-read lower bound, keeping the known rendezvous skeleton but letting
both data outlets and the second sorter connect arbitrarily. Up to two
extra ordinary levers may serve as a downstream decoder. The protocol was
frozen before running (see PROTOCOL.md). All contact orders, both fresh
data bits, exact one-data-contact by the appropriate material, arbitrary
sequences and pending idle returns are required; no bound on the number
of tips or contact count.

| Extra decoder levers | Candidate wirings | Fail fresh S | Fail fresh T after S pass | Fail reuse after fresh S/T pass | Pass |
|---:|---:|---:|---:|---:|---:|
| 0 | 6,561 | 6,462 | 99 | 0 | 0 |
| 1 | 1,000,000 | 985,100 | 14,900 | 0 | 0 |
| 2 | 214,358,881 | 211,202,244 | 3,156,629 | 8 | 0 |
| Total | 215,365,442 | 212,193,806 | 3,171,628 | 8 | 0 |

The C++ search runs DFS over the finite actual pair-of-marble positions,
lever bits and data-contact count; a reachable cycle is a permitted
infinite schedule. It then closes every reachable boundary under idle,
S and T. The two smaller spaces were independently exhaustively checked
using Python reachable-graph construction and topological elimination of
cycles; an independent fixed-seed sample of 8,192 larger-space wirings
plus all eight candidates that passed the fresh tests had matching stage
classifications.

## The eight tempting false positives

Every fresh-only survivor works when freshly initialized but fails on the
*second* call from an initial zero. Six lose their helper on ST; two give
the wrong read exit on TS. In all eight witnesses the first call can
finish with the helper fully home (not merely left pending). The bits
outside the data lever do not necessarily return to a ready decoding
state.

For example, netlist 166307907, with extra levers P,Q, has D0->Q, D1->Y,
Y(control)->P, Y(helper)->B, P0->Q, P1->exit1, Q0->Y, Q1->exit0.
It passes the two fresh calls. From a zero data bit, perform T: helper
flips D, visits Q at zero and returns to B via Y, leaving Q=1. A
subsequent S reads one at D but follows Y->P->Q, whose old one sends
it to exit0. Thus the data bit flips correctly and the helper is home,
yet the read result is wrong. A test that reinitializes the auxiliaries
between operations would miss this bug.

Witness.lean imports the existing relational SorterNecessity.Step.
It proves tick_sound and run_sound, then uses a kernel-reduced finite
contact checker to establish case166307907 and the other seven actual
two-call counterexamples. Each theorem exhibits the actual first
completed call from zero, helper at B and data complemented, reentry
preserving retained state, and a first wrong terminal/helper-loss
history. All have only standard propext dependency, no sorry/custom
axiom or compiler-trusted native decision. The Lean statements certify
the eight counterexamples, not the exhaustive search's candidate space.

A global impossibility for two sorters is **not** established. The screen
fixes B->X, X->C/H, C->B/t, H->D/B, one helper, one ordinary data lever,
up to two additional levers, independent initialized auxiliary states.
It does not exclude a different rendezvous skeleton, distributed
representations of the data bit, more levers, different primitive
semantics or an actual physical implementation.

The number of sites is not reduced: the k=2 family has eight sites and
is interesting because it trades sorters for ordinary levers. The
less-than-seven-site case k=0 also fails. No changes to the scientific
claim or physical qualification follow.

## Reproduce
```sh
g++ -O3 -Wall -Wextra -Werror -std=c++17 search.cpp -o /tmp/two-sorter
for k in 0 1 2; do /tmp/two-sorter "$k"; done > /tmp/screen.txt
cmp /tmp/screen.txt raw-results.txt
python3 verify.py /tmp/two-sorter --full > /tmp/replay.txt
cmp /tmp/replay.txt independent-results.txt
mkdir -p /tmp/two-sorter-lean
(cd .. && lean -DwarningAsError=true -o /tmp/two-sorter-lean/SorterNecessity.olean SorterNecessity.lean)
LEAN_PATH=/tmp/two-sorter-lean lean -DwarningAsError=true Witness.lean
```
The Lean version is 4.24.0. Python 3.10+.
