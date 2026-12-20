# Making the compiler and board agree on INC

The static source graph permits increment followed by an arbitrary
successor. Linear CM2 increment only falls through. The [lowering](../fraction-trial-lean/CM2Lower.lean)
puts each node in three slots. After the first increment, an extra
increment and positive decrement take the desired jump and cancel each
other. A bare wire uses just the latter two instructions. Conditional
decrement jumps in one step when positive and enters the trampoline
when zero. The proof checks actual list lookups, output, halt reflection,
and at most two units of transient counter growth within one block.

The compiler and board reference use independent datatypes.
`refStep` checks that mapping instruction constructors preserves each
step, axiom-free. `halt` equates the absent board-reference instruction
with an out-of-range compiler address. `loweredHaltingPath` produces a
reference path and `idealBoardResult` uses the ideal board refinement
to reach its actual halt port and recover the two outputs. The width
witness accounts for every CM2 instruction, including trampolines.

The primary bridge takes an already-numbered counter graph. In
`WorkedFraction.lean` the verified enumeration of the concrete
`[1/2]` controller produces a 60-instruction program, and the ideal
board is proved to halt with exactly `[3,0]` from `[12,0]`.
This is not yet a fixed universal tape input/output encoding or a
mechanical embedding.

With Lean 4.24.0, run `lake build`. The proof audit uses only standard
axioms and no native checker.
