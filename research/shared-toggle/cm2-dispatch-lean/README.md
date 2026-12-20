# A fixed CM2 program with a physical-model caller tag per instruction

A shared bank can do an increment or a conditional decrement, but
the marble must also find its way back to *the instruction that called
it*. The program fixes one caller tag beside each named instruction
inlet. At a checkpoint all caller tags and both bank tags are clear.
Initializing a checkpoint explicitly places the intended words and
marble inlet; no subsequent instruction resets either bank.

```text
 instruction i -- arm tag i --> wired bank and operation
                                      |
                     INC ordinary or DEC zero --> return lane zero
                     DEC positive -----------> return lane positive
                     INC overflow ------------> capacity terminal
                                      |
                            first armed caller
                                      |
                lane zero  --> i's fallthrough wire
                lane positive --> DEC's named jump wire
```

While the marble is in a bank, the runtime contains no saved caller
index. The parked bank's physical-model leaves are carried untouched.
On return, actual tag traversal selects the lane's first armed tag
and clears it before following a fixed continuation. The finite
instruction list describes connections in advance. Its index in a
ready or arming state names a physical site; no register arithmetic is
consulted to select or interpret a connection.

The two lanes implement [Dudenhefner's CM2 Definition 2](https://doi.org/10.4230/LIPIcs.FSCD.2022.16):
INC falls through, DEC falls through on zero, and DEC jumps after a
positive decrement. A target with no instruction denotes a source
halt. An overflow is instead a finite-capacity terminal with the
wrapped bank and its pending caller mark still observable. It is not
a reusable checkpoint or an acceptance event. The ideal model counts
inter-device transfers explicitly as connector transitions, not
collision time.

## Lean boundary

- `returningStep`: for any finite instruction list at a wired
  instruction, a checked tagged-bank passage determines the next
  named checkpoint by traversing the literal arm and return circuit.
  Both bank tags and all caller tags are restored, and the parked
  bank remains intact.
- `incInstruction`, `decInstruction`, `zeroInstruction` instantiate
  that structural result, discharging the arithmetic and port
  hypotheses with the previously proved bank.
- `capacityInstruction` handles the capacity terminal separately.
- `firstRealizes` and `noEarlierCheckpoint` show the certified first
  checkpoint's trajectory is an ordinary run and that it cannot skip
  a prior public point. The observer is not consulted by an ordinary
  transition.
- `aaB_witness` actually selects instruction 0 twice and then
  instruction 1, all using the same A.DEC inlet without resetting it.
  The three concrete instruction intervals are 122, 120, 164
  transitions; the 406-transition trace halts with A cleared and
  inactive B unchanged.

A returning instruction spends 28 leaf transits arming, its bank
passage, (44i+72) leaf transits in the return scan at site (i),
and four connector transitions. Caller tags use (32) leaves each
before counting their routing, support, or transport.

Run `lake build` with Lean 4.24.0. The exact linked component receipts
are in [tagged bank](../counter-tagged-lean/README.md) and
[caller scan](../counter-caller-tag-lean/README.md). The new project
checks the ideal connector composition; it does not yet produce an
independently flattened manifest of the full general dispatcher.
No custom axioms, placeholders or native evaluator enter these
proofs. The remaining steps to an end-to-end universality theorem are
to lift this checkpoint contract to finite runs and capacity-growth
prefixes, and to verify a universal source encoding and output decoder
for this precise CM2 convention. No manufacturing, collision or
physical connector claim follows.
