# Substitution in deterministic branchless contexts

This note supplies the explicit compositional law proposed by
[RELATED-ALGEBRA.md](RELATED-ALGEBRA.md), for ideal deterministic
single-token input/output components. It is a checked theorem over
finite or infinite site *types* (only finite execution prefixes are
asserted), not a claim that a finite physical board realizes unbounded
computation. See `Substitution.lean`.

## Why substitution needs more than matching a transition table

Consider replacing one switch in a larger circuit by a collection of
switches with the same external inlet and exit behavior. The next route
must depend only on the actually reached output; the rest of the
circuit must not see intermediate states of the replacement or have
its memory updated by it. This remains true when the output wire
returns to the same inlet. An undefined abstract transition cannot
justify fabricating a concrete exit.

Let `S`, `I`, and `O` be a site's retained state, input and output types. A
specification is the ordinary partial crossing operation
`I × S → Option (O × S)` in `Network.Component`.
An implementing `Machine` has a local microstate type `L`, an
initializer from the chosen input and retained state, a deterministic
partial local step on `L`, and a readout `L → Option (O × S)`.
The initializer must not already be an exit. The readout is the
actual local terminal state decoder, not a query to the spec.

A `Contract` supplies two independent proofs:

1. Every defined spec crossing has a positive, finite, bounded local
   first-exit trace with exactly the stated output and retained state,
   without premature readout.
2. If the spec crossing is undefined, all reachable local states have
   no readout. A stopped local trace or an endless internal loop are
   both permitted; neither is a successful crossing.

The second premise is essential. Without it, a local implementation
could leave the component from an input its specification rejects.

## The common concrete executor

`Concrete` separates public boundary configurations from active
local configurations. The boundary is a normal network location and
a store indexed by physical site identity. The executor's only
operations are:

- A boundary inlet activates that site's local machine, using its own
  retained value.
- An active site either performs its next native step, or, after an
  actual local readout, commits and follows the static output wire.
- A public exit has no next step.

Other sites are never passed to the active local machine. The saved
store stays unchanged throughout the local transaction. The active
site's previous boundary value in that store is not read while its
evolving local microstate is active; it is overwritten on commit.
This is suspended-state bookkeeping, not two interacting copies of
mutable memory. It is an ideal semantics for sequential substitution,
not a parallel-resource or concurrent-marble semantics.

A commit changes only the visited site. Static wiring may merge
outputs, revisit the same site immediately, or connect any permitted
sites. No special case calls the source evaluator to steer a marble.
The spec only appears in the proof, never in `advance`.

## Exact theorem and proof structure

| Checked declaration | Meaning |
| --- | --- |
| `active_lift` | A proved local prefix with no intervening exit executes unchanged within the larger context; the active site and saved store are preserved. |
| `first_exit_lift` | A local first exit after exactly k native steps becomes a global first exit after exactly k+2 events. The extra two are explicitly modeled dispatch and commit route events, not physical switch crossings. |
| `crossing` | Instantiates that lemma using a site's contract and proves every other site's memory unchanged. |
| `finite_context` | Every n-step successful spec prefix has a concrete trace between the associated boundaries, n ≤ events ≤ (bound+2)n. The tighter lower bound follows from positive local steps, but the shared theorem currently reports the weaker n bound. |
| `active_no_exit` | If no local readout ever arises, the concrete prefix coincides exactly with the native prefix, including a missing native step. |
| `undefined_no_boundary` | An undefined spec crossing cannot reach another concrete boundary on a positive finite trace. |
| `reflect_boundary` | Every reached concrete boundary from a boundary is the result of a finite spec prefix. |
| `context_iff` | The set of reachable complete boundary configurations is identical in either representation. |

The forward proof concatenates first-exit transactions. The reverse
proof is induction on the number of concrete events. If an abstract
crossing is defined, its proved concrete first exit cannot be later
than the putative reached boundary. Determinism fixes both traces,
so one removes that first transaction and applies induction to the
remainder. If it is undefined, the no-exit proof rules out the
putative later boundary. No assumption that a partial spec halt is
also an immediate concrete halt is used.

The theorem preserves the complete boundary configuration, including
all retained site values, not only the exit label. Therefore applying
the same typed observation function to either boundary gives the same
set of observed results. It intentionally does not identify internal
deadlock and divergence as the same execution: the refinement covers
successful boundary outcomes; both are noncompletion outcomes at that
interface. A richer spec with separate fault/progress observations
needs stronger local negative contracts.

## Actual S/L example and negative controls

`Example.pair` uses the existing `Basis.pairStep` local executor.
Two S/L sites implement the two-inlet double switch: first traverse
one blind line and then the other site's branching mouth. Each
primitive flips only its own retained bit. `pair_contract` proves
all starting bits and both caller choices at the two-native-visit
first exit, with both retained copies agreeing.

`Example.feedback` is a one-site external context. Its old-false
outlet loops back to the same inlet; its old-true outlet exits. Starting
false executes two double-switch crossings, four S/L primitive visits,
and four explicit dispatch/commit route events. `feedback_exit`
checks the exactly eight-event replay and original bit restored;
`feedback_no_early_exit` checks all shorter prefixes have no external
exit. No step counter or observer directs it. `cut_blocks` replaces
its internal connection with the existing cut implementation and
proves no third event can complete.

Two additional `Example.failed` machines implement an undefined local
crossing. The first blocks after activation, the second stays active
forever. Both satisfy the same no-exit contract, yet `blocked_dead_end`
and `divergent_active` prove clearly different microstep semantics.
No false success is asserted. These examples test both the meaning
and the limitations of the general contract.

## Relation to prior work and remaining obligations

[Chung et al., Gadgets and Gizmos, §6.2](https://arxiv.org/html/2612.10147v1#S6.SS2)
raise deterministic I/O switching as a future extension of their
traversal-language framework. Def. 5.3 and Thm. 5.4 already have a
boundary-to-boundary basis and an abstract verification theorem.
The result here provides a precise deterministic contextual
substitution law with explicit local evidence and event costs;
it does not yet give a behavior-preserving functor from the authors'
tensor/quotient/subgizmo construction, prove equivalence of the two
frameworks, or supply a universal algebra of all gadgets. General
relational simulation and first-exit semantics are also prior art
(see linked literature audit).

The current generic executor is hierarchical. A local implementation
may itself be a fixed primitive network with explicit state, as in
the two-S/L example. A separate flattening theorem is needed to
identify its event count with a single global flat primitive graph
rather than the deliberately explicit hierarchy dispatch/commit count.
Nor does the interface automatically authenticate arbitrary local
machines: each local definition must separately be tied to its real
primitive wiring. The generic certificate soundness in
`Certificate.lean` is useful here, but not imported as an automatic
proof of every possible local interface. Mechanical collision,
transport, timing, energy, and manufacturing qualification remain
outside this theorem.

## Reproduction

After the existing project dependencies have been built, with Lean
4.24.0:

```sh
lake env lean -DwarningAsError=true Substitution.lean
```

The check exits zero on this exact module. All fifteen printed
declarations use only standard `propext`, `Quot.sound`,
`Classical.choice`, or none; no custom axioms or proof placeholders.
