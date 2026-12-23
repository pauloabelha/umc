# Pitt: a fixed finite-control family with extensible tape

This ideal-model development follows [PITT.md](PITT.md),
[PITT-REFINEMENT.md](PITT-REFINEMENT.md) and
[PITT-OBSERVABLE.md](PITT-OBSERVABLE.md). The native §4 construction of
Pitt supplies the gear-row and query/compute transaction semantics.
The explicit finite-memory family below is our reconstruction of the
extendible-board obligation, not a separately published theorem of Pitt.

## Source, descriptor and capacity

`FiniteMachine rows` is a single fixed transition table with both
the current and next control states in `Fin rows`. `nativeMachine`
translates it to the earlier source convention; `native_at` proves the
two agree on all admissible states. The native `compileTable` then
materializes two possible actions per state row. This table does not
depend on tape size or input.

`FiniteConfig rows` stores a head position, the finite control state,
a symbol family, and a finite upper bound on possible nonblank cells
with a proof that every cell beyond it is blank. `ofInput` builds
such a configuration from a finite list. Blank means Boolean 0 in
Pitt's binary-tape convention. On each successful instruction,
`writeMove` updates the symbol at the preceding head and extends the
support certificate if necessary. We do not claim this support bound
is minimal.

A tape of extent E has available cells [0,E), i.e. natural-number
addresses 0 through E−1. The load criterion is

    max(head+1, support) ≤ E.

This includes any head beyond the input list and every possibly nonblank
symbol. `tail_blank` proves that all out-of-range symbols are blank for
a fitting configuration. `load` checks this descriptor only and
otherwise returns `none` (`load_insufficient`); it does not pre-run
the source. The source step relation here covers successful instructions.
The distinct halt, left-boundary failure, capacity and supply semantics
were proved in PittRefinement and PittObservable and are not silently
reclassified as successful source steps.

## Native local theorem to finite-family theorem

`local_first_exit` uses the prior `pair_first_exit` proof. Any
successful native source instruction with both endpoints fitting the
given extent returns to the next encoding after exactly five protocol
phase crossings. The target launches and intercepts two separate balls;
the initial and return checkpoints declare ideal unlimited hopper
replenishment. The proof of each local step is independent of future
source transitions and of any finite-prefix adequacy result.

`family` instantiates `MemoryFamily.Family`, and `finite_family`
establishes a sufficient finite extent for every successful finite
source prefix. Every wider initially loaded board independently simulates
that prefix. `exact_fitting_prefix` and `exact_family` sharpen the stated
phase upper bound to an exact phase count of five times the number of
successful source instructions.

These phase counts are not gear contacts, physical distances, seconds
or a cost comparison with Bickford's primitive site traversals.

## Stronger result: literal phase trace widening

Merely rerunning the same source prefix on a larger board would not
prove that its old phase trace is preserved. The separate proof
`phase_commute` handles individual native phase transitions, including
intermediate query, hopper-release, compute and return states.
`scan_found_extend` and `actionBus_found_extend` prove that enlarging
the depth bound preserves an already found marker, and preserves the
actual resulting marker writes of the action bus. Consequently a
successful `busCompute` pass or STM halt has exactly the same board
result.

`widening` instantiates the optional `MemoryFamily.Widening` interface.
`literal_phase_extension` then preserves every step of an old
nonfault phase trace, its retained-state effects, phase labels and supply
accounting. It does not reconstruct the initial configuration from a
source checkpoint or merely compare final outputs.

An earlier capacity failure can become a successful move on a larger
board, so it is explicitly excluded from the survival predicate, as are
invalid-marker, depletion and left-boundary faults. The generic widening
is at the ideal *phase* level: the native board representation is a
function of cell index, with available visits bounded by extent; the
embedding retains these functions without resetting their values.
For loaded and related finite-support configurations, their latent
out-of-range tail is provably blank. This is not an implementation of a
physical finite array or a proof that inserting fresh physical parts
preserves each collision, gear contact, connector route or timing.

## Verification

After the existing dependencies are built with Lean 4.24.0:

```sh
lake env lean -DwarningAsError=true PittMemoryFamily.lean
```

This check passes with zero warnings. The eleven principal audited
declarations depend only on Lean's standard `propext`,
`Classical.choice`, and `Quot.sound` as applicable. No custom axioms or
proof placeholders are present. The ideal hopper supply, full physical
geometry, and §6 polling/query-ladder integration remain as explicitly
stated assumptions or unformalized obligations.
