# One non-erasing fraction trial

Put the input x on A and clear B. A fixed run of p successive INC
instructions replaces each unit removed from A with p units on B.
The q scan ports then consume B one unit at a time. Returning to its
first port increments A. Therefore, after the scan, A holds the
quotient; the exit port holds the remainder. No arithmetic division
or remainder test directs a machine step.

A zero remainder is a hit. A nonzero remainder is a miss, but the next
fraction must see the original x. The miss path copies the residue by
a fixed number of INCs, reconstructs the product with a multiplier q,
then uses the same quotient scanner at p to recover x exactly.
In either case B is returned to zero.

`FractionProgram.allInputs` gives a positive finite path to the first
public exit for every natural input and positive p and q. The hit
value is (x*p)/q; the miss value is x. The quotient trace also gives
its exact positive transition count. The separate `finiteControl` theorem
bounds the reachable labels by `3p + 3q + 9`. Division and remainder appear
in the mathematical specification, not in the control code.

This is a local Lean construction inspired by the non-erasing
[published source reduction](../MINSKY-PROOF-ROUTE.md). Instructions
here have configurable successor labels and fixed connector transitions.
There is not yet a compiler of those connectors into the precise CM2
linear instruction list.

`FractionPriority.lean` assembles a static list of these trials. A miss
passes its restored register to the next fraction. A hit returns to the
first fraction with the new value; the end of the list halts without
erasing either register. `chooseFirst` and `chooseNone` specify the
independent arithmetic reference; `cycle` proves the first next public
checkpoint, `finiteRun` lifts a finite sequence, and `haltIff` and
`haltReflect` preserve and reflect halting and output. The `2/3, 3/2`
examples exercise first-match priority, a genuine miss then hit, and a
non-erasing halt. Exact CM2 lowering and the fixed universal input
encoding remain separate obligations. Unbounded natural registers here do not prove finite
physical headroom or hardware feasibility.

With Lean 4.24.0, run `lake build` in this directory. The reported
theorems use standard Lean axioms only, with no native checker.
