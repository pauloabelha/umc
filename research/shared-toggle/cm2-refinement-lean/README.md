# From a literal dispatcher to the arithmetic CM2

This refinement uses the ideal component transitions in
[CM2 dispatch](../cm2-dispatch-lean/README.md). The arithmetic machine is
independent of the dispatcher: its state consists of an instruction number and
two natural numbers. Increment falls through; decrement at zero falls through;
decrement above zero subtracts one and jumps to its instruction's target.
There is no instruction at a halted address. These are the rules of the CM2
instruction set in [Dudenhefner, FSCD 2022, Definition 2](https://doi.org/10.4230/LIPIcs.FSCD.2022.16).
The code defines its own arithmetic reference; it does not import an external
universality theorem.

## What the theorem says

At a named instruction inlet, decode the two paired words as binary numbers.
That relation applies only at boundaries. During a carry the low bits can be
cleared before the higher bit flips; a zero decrement temporarily borrows
through the entire word, then restores it. Neither is a source step before the
marble reaches its next named checkpoint. The arithmetic reference never
inspects those temporary states and it is not called by the dispatcher.

1. **One instruction (`single`, `noSkipped`).** With room for the next source
   state, follow the *first* next checkpoint, even when it is the same inlet
   at a later time. The active word represents the next arithmetic value.
   The idle word is unchanged, both operation tags are clean again, and the
   caller chain is clear. No intervening public checkpoint was passed.
2. **A finite prefix (`prefixLift`, `Lifted.executes`).** Apply the first
   theorem at each checkpoint; the full ordinary tick run is their
   concatenation. The witness records a separate stopping time and pair of
   physical-model words for every source instruction. If the final arithmetic
   address has no instruction, the board stops at its halt terminal while
   retaining both output words (`stop_iff`, `prefixHalts`).
3. **A different terminal (`fullInc`).** Incrementing a full bank takes its
   capacity port, not its halt port. The active word wraps to zero; the idle
   bank is still intact and the armed caller is left observable. In the
   arithmetic machine there is a next configuration, but it does not fit.
4. **More limbs (`extension`, `preciseExtension`).** Appending zero limbs on
   the high end preserves a bounded source prefix. At any corresponding
   checkpoint the wider words are exactly the shorter words with high zeros
   appended, by uniqueness of fixed-width binary representation. This is not
   equality of intermediate leaf states or tick counts: both passes of a zero
   decrement traverse the extra limbs.
5. **Enough finite memory (`finiteTrace`, `finiteHaltingTrace`).** Every
   specified finite arithmetic trace is realized by some finite board, with
   explicit little-endian binary initialization and both registers recoverable
   at halt. The allocator uses the whole supplied mathematical trace to witness
   a sufficient width; the board never uses that trace to execute.

None of this supplies a computable pre-run bound for arbitrary unbounded
computations, automatic growth of physical boards, or a proof that an external
universal source machine compiles into this exact CM2 with correct input and
output decoding. It is a refinement theorem for the ideal literal routing
model, not a lattice embedding or collision-based demonstration.

Run `lake build` with the pinned Lean 4.24.0 toolchain. `build.log` records
the successful clean build and axiom audit (only Lean's standard axioms).
