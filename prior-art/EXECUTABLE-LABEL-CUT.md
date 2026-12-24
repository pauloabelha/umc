# A finite executable insulation verifier

The preceding results reduce fixed-start safety to absence of a path from a
state pair to a rejecting sink. Until now the graph was a predicate defined
using classical choice and unbounded reachability, not an executable
verification routine. `ExecutableLabelCut.lean` closes that distinction.

* `backward` computes the vertices that can reach a target within k edges,
  using the preceding round once. The proof `backward_iff` gives both
  directions, including zero steps.
* `adjacency` implements the uncompressed labelled product from an explicit
  strict partial-function table and Boolean interruption relations.
  `adjacency_iff` checks the correspondence for every pair of vertices and
  every mask. `safe_correct` proves the N²-round algorithm equivalent to
  language equality on **every finite word**.
* `positive` performs one actual primitive step and then bounded backwards
  reachability on the enumerated physical configurations. This preserves
  positive self-return; zero-step reachability alone would incorrectly
  treat a stationary marble as an interruption. `positive_iff` proves
  equality to unbounded positive execution.
* `compile` derives the strict and interruption tables directly from
  `Network.advance`, with strict uniqueness proved in the previous
  development. `compile_strict` and `compile_extra` show exact correspondence.
  No user-supplied correctness claim about a table is assumed.
* `quotient_correct` composes these with the existing actual-wrapper
  quotient theorem. The covers of configurations, stores, letters and
  entrance labels must be exhaustive; these are constructive proof
  obligations. Decidable equality must be supplied for finite values
  (including full configuration and store). No assumed termination or
  progress; the finite positive-reach proof also covers loops.

For N enumerated retained stores the product has N²+1 vertices. The direct
list implementation uses at most N² backwards rounds, each inspecting up to
(N²+1)² candidate adjacency pairs. Adjacency itself enumerates letters,
stores and entry labels; circuit compilation derives transitions using
finite configuration reachability. This straightforward implementation is
polynomial in explicit enumeration sizes and primitive operation costs,
not in succinct circuit description size. In particular store enumeration
can grow exponentially in independently retained bits. We do not claim
optimal running time or a verified bit complexity bound.

The original terminating separation A/B is instantiated with eight literal
configurations, two stores, 16 labelled public arcs and two entrances. The
exact results for A unprotected, B unprotected, A first-entry protected,
A only second-entry protected are respectively false, true, true, false.
All four equalities are checked by kernel reduction (`by decide`), and
`Regression.repaired_ordinary_language` proves the repaired A's ordinary
quotient agrees with the strict language for every word. No native_decide,
external solver, assumed completed-call table or physical claim.

Run Lean 4.24.0: `lake env lean ExecutableLabelCut.lean` and
`python verify_integrity.py`. The existing paper's mathematical statement
is unchanged; this adds the executable verification bridge, not a new
complexity-class or priority claim.

Integration note (24 Dec): main advanced independently to b6e43765 while
this branch was being checked. Its new ResetCompiler handles the *reverse*
constant-reset graph-to-table construction, with a related backwards reach
routine. The present module handles the forward *circuit-to-safety* decision,
including positive self-return and the actual ordinary quotient. No claim
of novelty for shared backward reachability; a later integration should
factor the common graph routine rather than duplicate it. The audit here
is against the research branch's older pinned base, not the newer main.
