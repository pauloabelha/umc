# Pitt: typed observational refinement

This is an adapter *after* the source-faithful ideal proof. Read
[PITT.md](PITT.md) and [PITT-REFINEMENT.md](PITT-REFINEMENT.md) first for
the native mechanisms and exact limits of the construction.

## Source and target checkpoints

`SourcePhase.running` wraps Pitt's native finite-safe source
configuration. A successful source action moves to another running
configuration; when no action exists, the wrapper performs one explicit
halt-detection transition to `SourcePhase.stopped`. This models the
additional query/compute pair that actually reaches the STM interceptor.
It is an observation event, not a further Turing-machine instruction.

The target is the already-executable `PittRefinement.Target`: native
board and phase, plus a declared unlimited ideal hopper supply.
`localStep` uses the preexisting `safeRefinement.transition` and
`safeRefinement.halt` obligations. These were proved from the five- and
four-crossing native first-exit theorems respectively. No additional
implementation of a native transition is hidden in this adapter.

`related` is a concrete instance of a relational checkpoint interface.
Pitt's native proof restores the one-hot running board and an exact
destructively read terminal board. Equality to those canonical
checkpoints suffices; the shared interface does not require other
machines to restore all auxiliary representation choices.

## Typed output

`HaltOutput` retains all three relevant source values: state, head
position and the whole Boolean tape family. The target's executable
`readout` only accepts a `stopped` route; the route label gives the
state, the head is obtained by scanning its actual retained marker and
the tape is the actual retained symbol family. It does not check the
source-safe predicate or call the source. `faults_unobserved` shows
capacity, left crash, depletion and invalid-marker phases cannot be
misclassified as a successful halting output even outside the safe
domain. `agree` proves exact source/target output equality at each
related checkpoint; `stops` establishes that once stopped there is no
next native crossing.

## Result and limits

`refinement` instantiates the shared `Observable.Refinement` with
bound five **protocol phases**, not five physical gear contacts.
`observation_iff` proves both directions of existence of a reachable
typed halt output: every such source output can be observed in the
target, and every such target output corresponds to a source execution.

The instance is expressly for the finite-safe domain, where *all*
reachable source configurations fit the configured finite control and
tape and do not crash to the left; the external supply is ideal and
unlimited. Native finite-precharged-supply and prefix extension proofs
are separately present in PittRefinement.lean. This theorem neither
certifies mechanical geometry nor proves the complete §6 single-hopper
polling protocol or an unbounded physical machine's universality.

## Reproduction

With Lean 4.24.0, after compiling the existing dependencies:

```sh
lake env lean -DwarningAsError=true PittObservable.lean
```

The check exits zero. The fault lemma uses no axioms; the adapter and
equivalence use only standard `propext`, `Classical.choice`,
and `Quot.sound`. No proof placeholders or custom axioms.
