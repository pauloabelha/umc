# What the marble must simulate

The marble is at the entrance to an instruction. The two counters are
elsewhere on the board. On the way to a counter, several callers share
the same rail. On the way back, the marble must return to the instruction
that sent it. The value in a register does not tell it who that was.

That is why a counter and a computer are different constructions. The
counter needs a device that carries a bit. The computer also needs a
device that carries a continuation.

![Two independent proof obligations: physical-route refinement on the left and the published compiler chain on the right, meeting at a fixed two-counter program.](minsky-proof-route.svg)

*Figure. The two sides meet at the same instruction semantics. The dashed
connections are obligations, not claimed theorems about this UMC board.*

## The board side: use wires as continuations

The reference instruction set is the positive-jump variant. `INC(r)`
increments and goes to the next instruction. `DEC(r,q)` goes to the next
instruction unchanged at zero; otherwise it decrements and goes to
`q`. These rules are [CM2, Definition 2](https://doi.org/10.4230/LIPIcs.FSCD.2022.16).
For UMC, leaving the finite program is represented by an explicit halt
port. Capacity exhaustion has its own port and is not a halt.

1. **A bit gives a local branch.** In an increment limb, the marble
   flips one copy and then branches on the old value of its other copy.
   The two copies agree again at the boundary. Repeating the limb gives
   [carry and borrow for every positive width](counter-limb-lean/README.md).
2. **An operation tag says why the marble is at the edge.** A raw
   increment overflow and an increment that restores a zero decrement
   use the same bank edge. The actual retained tag distinguishes them;
   [the proof](counter-tagged-lean/README.md) checks both routes and the
   removal of the temporary tag.
3. **A caller tag says where to go next.** A [two-bank transfer](counter-dispatch-lean/README.md)
   already proves, with fixed continuations, that A reaches zero and B
   holds the original sum. A general dispatcher must additionally arm a
   caller before merging, find the caller on the correct return lane,
   clear the mark, and take that caller's wire to the next instruction.
   Neither the simulator nor the proof may supply that identity from an
   external instruction scheduler.
   The [caller tag and its scan](counter-caller-tag-lean/README.md)
   are checked separately. The [general dispatcher](cm2-dispatch-lean/README.md)
   now wires those scans to the instruction-specific continuations of
   any finite CM2 program in the ideal connector model.

For the full board theorem, relate an instruction checkpoint to the
reference program counter and the two decoded integers. Each reference
step that fits must reach the **first** next checkpoint in finitely many
positive primitive transits, preserve the unused bank, and leave any
temporary marks ready for reuse. State a separate capacity case, prove
prefix preservation when high zero limbs are added, and check initialization,
halt, and output. An arbitrary-width verified bank is not a proof of this
whole-board theorem.

The [finite-run refinement](cm2-refinement-lean/README.md) now supplies
that statement for the ideal connector model: a supplied finite
halting CM2 trace fits some width, and the ideal board returns both
registers. A wider zero-extended board has the same ordinary decoded
checkpoints, not necessarily the same number of local transits. A
standalone flattened circuit and mechanical embedding of the general
dispatcher have not yet been validated.

## The source side: preserve the result

The reference [Coq library chain][tm-bsm] provides a concrete construction
to port, not an axiom to add to Lean. For a **fixed** Turing-computable
relation on natural inputs and outputs, it yields one binary-stack
program, then [one many-counter program][bsm-mm], then [one regular
FRACTRAN program][mm-fractran]. The latter's input is a fixed encoding of
the arguments. Its terminal integer encodes the output in one designated
prime exponent, recovered by iterated division by that fixed prime.

The important final reduction is [`fractran_mma_sound`][fractran-mma]
and its converse: if the FRACTRAN computation starts at (x) and
terminates at (y), the two-counter computation starts with ((x,0)) and
terminates with ((y,0)). The non-erasing simulation has a positive
step lemma and a final no-rule case that preserves the current value.
Do **not** use the adjacent halting-reduction wrapper
`fractran_mma0`: it deliberately clears the counters. The separate
[`mma_mm2_step_equiv`][mma-mm2] matches this program to the positive-jump
counter instructions; rebase its instruction indices explicitly. The local
[Lean endpoint checks](counter-dispatch-lean/ReferenceEndpoints.lean)
verify the three-slot instruction effects and this decoder on canonical
outputs. They neither port the source simulator nor guarantee finite
headroom. The INC trampoline transiently uses two extra units on its
register; a zero DEC trampoline uses one. Bound these intermediate values,
not just the values at instruction checkpoints.
The [single-fraction trial](fraction-trial-lean/README.md) now verifies a
non-erasing hit or miss using only local counter operations and fixed
control connections. The ordered scan now proves first-match selection,
non-erasing halt and output reflection for finite FRACTRAN programs.
A [checked lowering and bridge](cm2-compiler-bridge-lean/README.md)
compile any already-numbered counter graph to a linear CM2 list
and carry its finite halting output to the ideal board. The nested FRACTRAN controller is now [enumerated](fraction-trial-lean/FractionLayout.lean)
with a closure theorem for every finite positive fraction list. The
[worked half-program](cm2-compiler-bridge-lean/WorkedFraction.lean) now
reaches the ideal board’s halt with decoded result 3 from input 12.
The [general FRACTRAN-to-CM2 result](fraction-trial-lean/FractionCM2Result.lean)
now excludes the fault address from canonical inputs and reflects
halt and output. [The board theorem](cm2-compiler-bridge-lean/FractionBoard.lean)
realizes any such finite halting execution with enough limbs. [Ideal-board halt reflection](cm2-halt-reflection-lean/README.md)
now excludes capacity or a modeled broken wire from acceptance.

For fixedness, start with a [verified fixed universal tape interpreter][univ].
Its canonical input includes both the source machine description and
source tape. We still owe an explicit fixed adapter from a natural-number
code to that tape representation, and a fixed adapter from the designated
terminal source tape to the natural output. Only then compile that one
interpreter-and-adapters program. The finite UMC board may vary in how
many blank limbs it has, not in how it decides the next instruction.

[The POLYGAME route](POLYGAME.md) fixes one published fraction table; the full
Lean port of its catalogue theorem is still open.

## Why two theorems, rather than one slogan?

The right-hand reduction tells us *what program* to wire. The left-hand
refinement tells us *what our parts actually do*. Neither can stand in
for the other. Nor does either replace collision and construction tests.
The live two-bit counter is evidence for transporting and reusing the
same marble, not evidence that the board already implements the
universal program.

[tm-bsm]: https://github.com/uds-psl/coq-library-undecidability/blob/11c41e0637f0c5219ad1c4c92d11609b7e072c31/theories/StackMachines/Reductions/TM_computable_to_BSM_computable.v#L1877
[bsm-mm]: https://github.com/uds-psl/coq-library-undecidability/blob/11c41e0637f0c5219ad1c4c92d11609b7e072c31/theories/MinskyMachines/Reductions/BSM_computable_to_MM_computable.v#L614
[mm-fractran]: https://github.com/uds-psl/coq-library-undecidability/blob/11c41e0637f0c5219ad1c4c92d11609b7e072c31/theories/FRACTRAN/Reductions/MM_computable_to_FRACTRAN_computable.v#L29
[fractran-mma]: https://github.com/uds-psl/coq-library-undecidability/blob/11c41e0637f0c5219ad1c4c92d11609b7e072c31/theories/MinskyMachines/MMA/fractran_mma.v#L184-L277
[mma-mm2]: https://github.com/uds-psl/coq-library-undecidability/blob/11c41e0637f0c5219ad1c4c92d11609b7e072c31/theories/MinskyMachines/Reductions/MMA2_to_MM2.v#L142
[univ]: https://github.com/uds-psl/tm-verification-framework/blob/e69a69a463b5ad4693a1f3f86571839e52c56329/theories/TM/MultiUnivTimeSpaceSimulation.v#L583-L602
