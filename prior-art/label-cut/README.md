# Exact directed label-cut equivalence

This development follows the independent review of the earlier
selective-insulation manuscript (main 39b729c). See PRIOR-ART.md
for positioning and reviewer_replay.py/.txt for the exact reproduced
finite checks supplied by the reviewer. The original PDF remains in
the owner's private files, not copied into this repository.

## The correction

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

## Reverse direction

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

## Exact gap and uniform mask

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

## Scope

All costs count protected public entrance labels. Padded identity
stubs in the formal circuit are not physical component counts. The
reverse reduction uses a graph-dependent single-site table, not a
fixed two-state kit, fixed primitive library, or geometric/multi-agent
hardness result. This is a specific realization of a known labelled-cut
optimization structure. Prior work already establishes similar abstract
graph reductions in sensor selection and regular constraints. No
priority or publication acceptance is asserted.
