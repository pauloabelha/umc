# A verified executable round trip

The forward checker in `ExecutableLabelCut.lean` (research branch
`5effa54039f975f81e4b4facdb0f0ecf4df3ba2e`) and the reverse constant-reset
compiler in main
`b6e437651d51f21f94f777c0d34c8a37fe4e6de8` arose separately. This integration
imports the twenty new Lean source modules from that main commit byte for
byte, retaining all prior research modules and the union of audit obligations.
It is a source/proof integration only; the newer manuscript editions on main
remain on main, and no main files or public deployment were changed.

The new `ResetExecutableBridge` module establishes:

* `levels_membership`: for every bound and vertex, the reverse compiler's
  backwards search returns the same membership predicate as the generic
  executable forward checker's search. It does not assert equality of list
  order or replace either implementation.
* `graphSafe_correct`: the direct Boolean graph cut test is equivalent to
  disconnection under the selected labels. The finite vertex cover justifies
  the search bound; no graph reachability oracle is assumed.
* `resetSafe_correct`: constructing a constant-reset table with the explicit
  edge test, forming its real primitive circuit, and compiling that circuit to
  the forward finite-product safety checker gives exactly the source cut
  predicate. The proof enumerates actual states, stores, ports, letter pairs,
  and primitive configurations, and proves coverage. Neither transitions nor
  correctness of the resulting circuit are supplied as arbitrary premises.
* `compiler_checker_commutes`: both executable decisions are equal for every
  Boolean mask (including auxiliary inputs, projected by `restrict`).
  The original compiler theorem accounts for auxiliary masks. The theorem
  checks equality of decisions, not isomorphism of graph vertices or optimal
  running time.
* `oneEdge_direct`: kernel evaluation (`decide`) tests the graph with one
  edge in both mask conditions. `oneEdge_compiled` proves the corresponding
  results of the compiled circuit via commutation, rather than claiming an
  expensive concrete simulation was run.

The direct graph check should be preferred computationally. The expanded
constant-reset table and generic product may be far larger than the original
graph. This is a verified reference round trip, not a claim of faster graph
algorithms, a new general complexity classification, or a mechanical
qualification. The one-core table still has a state set whose size depends on
the graph. No fixed two-state toy vocabulary or autonomous physical reset is
implied. All computations concern the existing ideal, finite circuit model.

Reproduce with Lean 4.24.0 and `python verify_integrity.py`. The audit checks
that the commuting theorem depends on the actual compiled rows, primitive
advance, the literal quotient theorem, and the cut/graph algorithm.
