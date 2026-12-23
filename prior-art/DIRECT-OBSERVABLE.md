# Direct binary compiler: genuine first-exit refinement

This is a separate adapter for the original parametric direct compiler
(`research/shared-toggle/universality/{Dispatch,Design,Direct}.lean`), not the
fixed seven-state universal line already verified in `UMCObservable.lean`.
The original source modules are unchanged.

## Why an endpoint theorem was insufficient

One tape square of the Direct compiler comprises a central data switch and
multiple ten-switch caller flags. An instruction traverses several banks, and
sometimes enters the same square again through its odd-numbered correction
caller. Marking every bank crossing as ready would be wrong. Even an exact
terminal-to-terminal step count alone does not exclude a premature checkpoint.

## Derivation (kernel-checked)

- `wireView` and `dataView` expose the actual native wire functions by
  definitional equality, including their private helper definitions. No
  replacement circuit is posited.
- `cutReturn` cuts each return wire and labels its end by the actual square,
  caller and old-bit lane. `cut_local` proves every edge of the cut graph stays
  inside its tape square or reaches a terminal. `reconnect_wire` proves
  reattaching all cut return wires gives exactly the original circuit's wires.
- `restore_path` lifts a native primitive `Steps` proof in the cut graph to
  a `SquarePath` in the reconnected graph. The cut graph cannot continue after
  an exit. Every proper position of this lifted trace lies inside the original
  tape square. It uses no source-machine transition and never manufactures a
  next position. `call_square` specializes this theorem to the original
  `Direct.call_exact` certificate.
- `instruction_square` follows the original `Direct.instruction_exact`:
  either one call changes the bit, or the first call returns to the odd
  correction caller in the same square and a second call restores the bit.
  The latter two paths compose without introducing a ready checkpoint.
- `squareStep` invokes the original `FixedNeighbor.step (Direct.board M)`.
  Its additional Boolean is strictly an observation of whether the last
  primitive hop crossed *tape-square* addresses or entered a terminal.
  `square_erase` proves that discarding the annotation reproduces the original
  run exactly, including dead ends and exact primitive counts.
- `square_prefix`, `square_finish`, and `square_first_exit` prove all
  positive proper trace positions are non-ready, and the final move or
  terminal is ready. These are consequences of the native primitive paths,
  not a checkpoint predicate derived from a source interpreter or instruction
  counter.
- `refinement M` instantiates the shared `Observable.Refinement` for every
  binary source table and every starting configuration. It uses the original
  `Direct.cost` bound `20+40*n` primitive-switch visits per instruction.
  The tape and halt address/state are observed from actual stored bits and
  terminal labels. Invalid terminals have a distinct observation (`none`
  sink tag), excluded by the related source checkpoints.
- `exact_observation` invokes the shared theorem; `native_observation`
  proves exact equivalence to the original Direct native observation;
  `original_universality` recovers the original all-programs halt/output
  equivalence, rather than replacing it with a new source theorem.
- `unary_observation` checks the same unary-erasure trace in the shared target:
  precisely 405 primitive-switch visits and halt at (head=1,state=2) with blank
  tape. The earlier native footprint remains 183 switch sites for three
  3-state squares. Native visit, double-switch and Turing Tumble phase counts
  are distinct measures, not a physical time comparison.

## Scope and reproducibility

This is an ideal recursive native graph theorem over signed addresses,
excluding transport geometry, energy, tolerances, collisions and elevators.
It does not by itself establish a new finite-radius Direct compiler (the
actual fixed seven-state line has a separate finite-family proof). It does
close the prior missing first-exit obligation for the Direct compiler's
same-square correction and gives a second independent native UMC realization
of the common checkpoint interface.

From the prior-art directory with the integrated Lake dependencies already
built, using Lean 4.24.0:

```sh
lake env lean -DwarningAsError=true DirectObservable.lean
```

All ten printed axiom audits use only Lean standard axioms
`propext`, `Classical.choice`, `Quot.sound` (subsets thereof), without
`sorryAx` or custom axioms.
