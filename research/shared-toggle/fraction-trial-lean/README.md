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

## The finite controller

`FractionLayout.lean` gives the nested controller symbolic INC, DEC or
connector instructions and enumerates their ports in a finite table.
For a table passing the static closure check, `targetFinite` connects
source steps to a flat CM2 program. The certificate checks labeled
destinations when compiling, not while the registers run. `checkAll` proves that it passes for every finite positive fraction
list. The [result theorem](FractionCM2Result.lean) rules out fault from
canonical input. Every observed linear CM2 terminal is the designated
halt with the exact reference result in the first counter and zero
in the second.

For the concrete program `[1/2]`, the target has 60 instructions.
From register word `[12,0]` its first exact halt is at tick 211 with
`[3,0]`; the earlier ticks remain within executable code. This witness
does not exercise universal tape input encoding.
