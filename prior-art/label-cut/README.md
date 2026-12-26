# Entrance protection and directed label cut

[When May a Marble Stop?](../fun-label-cut-edition/FUN.pdf) · [Student guide](../student-label-cut-edition/STUDENT.pdf) · [How Much Can Two Visits Compute?](../short-call-edition/SHORT-CALLS.pdf) · [Prior art](PRIOR-ART.md)

All four developments refer to the actual boundary operation. Moving a public mark to a one-way entrance leaves every completed call available. A real interrupted return to the old inlet disappears while an inert loop remains possible at the named entrance.

## Executable compact label-cut compiler

The newer proof track adds [ExecutableLabelCut](../ExecutableLabelCut.lean).
Its `safe_correct` theorem links the backward reachability checker to the
explicit safe-disconnection relation; `quotient_correct` links compilation,
the positive and extra transitions, the quotient label-cut relation, and
native network advance. The integrated dependency audit retains these
two obligations **alongside** the older full-reset, short-call and
boundary-spectrum checks. This does not erase the distinction between
the compact explicit-table construction and the reset-preserving one.

## Four results and their proof files

| Result | Main declarations under `PriorArt` | What the proof checks |
|---|---|---|
| 1. Full reset | [ResetTable](../ResetTable.lean) `network_reset_in_two` and `hidden_constant`, [ResetCut](../ResetCut.lean) `quotient_iff_cut` and `quotient_budget_iff`, [ResetCompiler](../ResetCompiler.lean) `compile_correct` and `materialize_correct` | Every original call ends with the same exit and store. Projection and extension preserve feasibility at each budget. The executable compiler lists the intended rows exactly once. |
| 2. Minimal memory and short failures | [OneBitGap](../OneBitGap.lean) `one_bit_gap`, [TwoLetterCover](../TwoLetterCover.lean) `quotient_iff_cover`, `missed` and `zero_or_one`, [InjectiveCalls](../InjectiveCalls.lean) `quotient_least` | A single retained bit gives the 1 versus k gap. The separate vertex construction has shortest bad length two. Injective completed maps force same-input stops to preserve the store. |
| 3. Short-call networks | [Binary](../LocalBinary.lean) `marker_iff`, [bridge](../LocalBinaryBridge.lean) `quotient_iff_cover`, [converse](../BipartiteRealization.lean) `quotient_realizes`, [certificate](../LocalMatching.lean) `matching_optimal`, [uniform](../LocalUniform.lean) `quotient_iff_cross`, [three visits](../LocalThreeVisits.lean) and [three states](../LocalThreeStates.lean) `quotient_iff_not_wins` | The exact bipartite constraints, the converse, matching certificates, the one-terminal uniform criterion and both source simulations including the visit bounds and arbitrary public scheduling. |
| 4. Shortest witnesses | [SharpBound](../SharpBound.lean) `sharp_quotient_bound` and `small_quotient_cut`, [SharpMachine](../SharpMachine.lean), [SharpLinear](../SharpLinear.lean) `exact_linear` and `exact_literal_classes`, [SharpQuadratic](../SharpQuadratic.lean) `exact_quadratic` | Terminating calls have a cut graph of N+1 vertices before compression and shortest bad length at most N+q−1. Exact tables attain it at every 1 ≤ q ≤ N. With divergence, 2n+1 stores can need n²+1 letters. |

Use `python3 verify_integrity.py` from the parent directory with Lean 4.24.0 on PATH. The [build receipt](../verification.log) reports the complete project. The [dependency gate](../Integrity.lean) checks that the main conclusions use their designated semantic lemmas. The [replay suite](../protection-experiments/README.md) runs separately. It preserves the original `reviewer_replay.py` and checks the extra unused target stores on a temporary copy.

The kernel checks semantic results, compiler correctness, row counts, reduction equivalences and exact witness lengths. The papers give running times and complexity arguments, including the imports of Vertex Cover, deterministic switch reachability, matching and polynomial-space results. A matching of equal size certifies a proposed cover in Lean. The proof that such a pair can always be constructed in polynomial time uses the standard matching theorem.

## How the full reset works

A completed control call would reset the cursor, so only interrupted self-returns can move it. After a move on p the next visit on p must reset. The selector first handles paths using one or two open colours. Otherwise it can certify that two different colours p and q are open by actually moving on both. Their alternating stops can then search the outgoing list of a compressed graph in which p and q are free. Every other colour r has to be tested by its own interrupted return. A target edge gives a forbidden cross-return.

For n vertices and m labels the implementation uses 2m inputs, 2+m+2m²n(mn+1) stores and their product in table rows. This includes padded slots, all ordered pairs and unreachable copies for equal colours. `ResetCompiler.materialize_length` counts the emitted rows and `materialize_unique` rules out duplicates. The four-vertex path with three distinct labels has 941 stores and 5,646 rows. The compact construction below is a useful alternative when completed calls may retain information.

## Why one representative per bad word is enough

The abstract tagged-witness result still holds, but the earlier
commentary about requiring every witness was too strong in the
concrete ordinary/strict model. Each genuine interruption is tagged
by its destination input and strict idle loops are available at all
public labels. A surviving bad history can contain a protected
input endpoint only as an inert self-loop. Delete every such letter.
The resulting history is still ordinary, contains no protected
endpoint, and is still bad (otherwise reinsert those inert loops
into a strict execution). Thus checking one arbitrary tagged witness
per bad word is sufficient **when ranging over all bad words**.
For a single isolated bad word, different witnesses can still have
different tags.

`WordEndpoint.endpoint_iff`, `representative_iff`, and
`quotient_endpoint_iff` verify this without replacing the general
`SelectiveResidual.fixed_mask_iff` theorem.

## Forward direction

Define product vertices (ordinary store, strict store), plus one
rejecting sink. Each unprotected ordinary transition follows its
letter through the deterministic strict automaton. Genuine
interruption permissions bear their original endpoint label, while
strict transitions are free. If strict has no such step, the edge
leads to the sink. A mask retains every free edge plus each labelled
edge whose label is unprotected. A failure path exists exactly
when a finite word survives the mask and is rejected strictly.

Free-only paths cannot fail from the diagonal initial pair.
`LabelCutForward.compressed` replaces each colour edge by all its
free-prefix/free-suffix combinations, giving a standard directed
labelled graph. Expansion and contraction are checked; there is no
free-only source-to-failure path. Consequently the feasible masks
are identical and any label-additive protection objective is
preserved. This tag-product route is an alternative to the
word-endpoint construction proposed by the reviewer; unlike that
construction it applies to the general tagged relation.

`LabelCutForward.safe_iff_label_cut` and
`LabelCutQuotient.quotient_iff_label_cut` establish the actual ordinary
quotient/strict-language equivalence for all masks. Strict functionality
is not a new premise: it is derived from the original completed-call
function and inert loops. A finite store cover of length N gives
a rejecting witness of length at most N² (cycle-pruned product);
`bounded_quotient_counterexample` lifts the bound to actual observations.
The list may contain duplicates; take the explicit enumeration of
distinct stores for the stated N.

For explicit tables, enumerate deterministic primitive trajectories
until terminal, undefined step, or a repeated configuration, recording
positive returns before stopping. Then construct the product, free
reachability closure, and each labelled edge's predecessor/successor
pairs. A graph on N²+1 vertices has at most |J|(N²+1)² distinct
compressed edges. Its construction and mask verification are
polynomial in the explicit size. The algorithmic complexity argument
is separate from the verified semantic graph relation and witness bound.

## Compact reverse direction without the full-reset promise

Any finite directed coloured graph with different source and target
can be represented by finite outgoing edge lists (including loops and
parallel edges); discard edges leaving the target. At least two colour
labels can be obtained by adding an unused dummy if necessary. Assign
each colour a distinct-other control input, e.g. cyclic successor in
the palette. The one-site table has a ready and paused state per edge
plus a dead state. At a non-target edge, a genuine self-return on its
colour pauses, then a completed control call moves to the destination.
Completing the original self-return restores ready. Completed calls
cycle outgoing edges at the current vertex. A target edge yields a
cross-input stop if its colour is open. One terminal output, and all
calls from all states execute one or two core visits and terminate.

`LabelCutNative` proves the graph reachability invariant and exact
bad-word witness in the native transition table. `LabelCutNetwork`
maps that table and walk to the actual circuit and ordinary quotient:
`quotient_iff_cut` means the selected labels form a graph cut exactly
when the wrapped quotient equals the original completed-call language
with inert public observations. `LabelCutQuotient.every_graph_call_two_visits`
is the actual circuit-run completion bound.
`all_graph_strict_languages_equal` proves equality of the decorated strict
languages for every pair of retained stores of every encoded graph.
This is language equality, not equality of the resulting stores.
The decision problem and every additive cost on actual labels are
preserved; unused dummy labels are never necessary.

Every graph vertex contributes its outgoing list; 2|E|+1 store tags,
one input per colour, one output tag for every named return destination
plus one terminal. The full table has O((|E|+1)|C|) entries, each
formed from the edge, its source/destination and fixed cyclic successor.
The finite graph representation requires no routing oracle. The
quotient correctness is kernel checked; the explicit table size and
polynomial-time conversion argument remain mathematical prose.

## Gap and uniform mask for the compact encoding

For this graph encoding, uniform safety requires precisely the colours
on target-entering edges (`LabelCutNetwork.uniform_quotient_iff_target_colors`).
The explicit graph with one upstream edge and k parallel downstream
target edges of distinct colours has a fixed-start optimum of 1 and a
uniform optimum of k for every positive k. `LabelCutGap.quotient_gap_realized`
and `quotient_count_lower_bounds` check actual feasible masks and their
finite protection cardinalities, not only a qualitative separation.

## Auxiliary reachable-region corollary

`ReachableResidual` proves safety from a designated store propagates
along strictly completed prefixes whenever the strict relation is
functional. If one store reaches every store strictly, fixed-start
and uniform safety coincide. Locally unsafe interruptions from the
strict-reachable region give forced labels; labels of extra steps
leaving that region give escape labels. Every sound mask protects the
forced labels; protecting both sets is sufficient. For the combined
requirement of language safety and exact retained-store confinement,
the union is necessary and sufficient (`safe_confined_iff`). These are
abstract transition-system theorems, not additional physical claims.

## Scope of the explicit-table equivalence

All costs count protected public entrance labels. Padded identity
stubs in the formal circuit are not physical component counts. The
explicit-table reverse reduction uses a graph-dependent single-site table, not a
fixed two-state kit, fixed primitive library, or geometric/multi-agent
hardness result. This is a specific realization of a known labelled-cut
optimization structure. Prior work already establishes similar abstract
graph reductions in sensor selection and regular constraints. No
priority or publication acceptance is asserted.
