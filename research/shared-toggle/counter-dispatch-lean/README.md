# A two-bank transfer machine with fixed continuation wires

Connect two independently retained banks. The program is two named
inlets and their output wires:

```text
        nonzero                 ordinary
 A.DEC -----------> B.INC ------------------+
   ^                                        |
   +----------------------------------------+
   |
   +------ start here

 A.DEC -- zero --> HALT
 B.INC -- overflow --> CAPACITY(B)
```

In Dudenhefner's [CM2 Definition 2](https://doi.org/10.4230/LIPIcs.FSCD.2022.16),
take index 0 to be INC of B (fall through), index 1 to be DEC of A
(jump to 0 on successful decrement, fall through on zero), and leave
index 2 outside the program. Start at index 1. Here no numeric program
counter is loaded or examined by the routing engine: the marble's
current named inlet is the program point. The parked bank's two leaf
vectors, including its tag, remain unchanged until a wire gives it
control. The initializer assigns both words and tags exactly once.

**Parameterized result.** For any two nonempty widths whose B bank can
hold the sum of the initial values, `transferVerified` produces a
positive finite transit count, exits with a genuine halt, leaves A
all zero, and leaves B the old sum at its original width. The proof
extracts the next bank's inlet and physical state from
`transferDec` and `transferInc`. On the proof side, the arithmetic
value of A decreases; on the execution side, no device inspects that
value. `segment` lifts any tagged bank run while carrying every
individual leaf of the parked bank unchanged. `noEarlyStop` excludes
any earlier terminal port in a successful run.

| Fixture | Check |
| --- | --- |
| A=3, B=1 | B=4, A=0 and HALT after 88 leaf transits. |
| A=1, two-bit B=3 | Distinct CAPACITY(B) after 34 transits; the already committed decrement of A is not undone. |
| Remove A.DEC-positive wire | BLOCKED after 18 transits; A changed, B did not. An absent wire is not HALT. |
| Send A.DEC-positive back to A.DEC | Three consecutive positive calls on the same bank followed by its zero route; HALT after 76 transits with B unchanged. |

`export_trace_check.mjs` takes the pinned JavaScript tagged bank
wires, renames the two sets of leaves, and replaces their output
addresses by the displayed fixed connectors. Its runner reads a leaf
only when the marble visits it. The resulting full leaf traces and
terminal vectors for all four fixtures are checked in Lean; the
nearby proofs are not limited to those sample inputs.

## Scope

This is a real two-instruction program, not a compiler for all two-counter
programs. The reusable wiring layer has one caller per bank operation.
A program with two distinct callers of the same inlet needs a retained
caller identity or an explicitly constructed alternative. No such
multiplexing interface is assumed here. In particular this result does
not establish general instruction dispatch, universal source encoding,
or output-preserving universality. No collision, transport geometry or
hardware qualification enters this ideal-machine proof.

## Reproduce

From this folder with Lean 4.24.0 and Node on PATH:

```sh
set -o pipefail
node export_trace_check.mjs | cmp - TraceCheck.lean
lake build
```

The proof audit uses only standard Lean axioms; the four example
witnesses use none.
