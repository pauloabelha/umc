# Selective insulation: residual languages versus hitting sets

**Scope:** ideal discrete operational paths, not collision physics. The
published-style tagged contraction correspondence for this selective
wrapper is proved by `OperationalQuotient.wrapped_quotient_iff`. The
previous full-insulation theorem remains unchanged.

The wrapper circuit is the established `BoundaryWrapper.wrap`: all
potential fresh identities have their own retained sites. We expose a
chosen subset; the remaining identities are inaccessible from public
entries and from old wiring. Consecutive completed calls are invariant:
each protected entrance adds exactly one visit, each unprotected entrance
adds zero, and auxiliary stores remain unchanged
(`SelectiveInsulation.selected_run`, `selected_completion`,
`selected_trace`). This is a logical visit count, not a toy part or
manufacturing cost; removal of unused identity sites is not formalized.

The key abstraction uses strict and interrupted path-block transitions,
not a predicate asserting the intended circuit behavior. A genuine
positive traversal reaches an exposed input or output; inert observations
have zero work. The literal selected wrapper allows precisely those
positive original paths whose endpoint is not a protected input
(`SelectiveOperational.selected_moved_iff`, `actual_eq`; injective
original input labels). The fixed initial wrapper stores are embedded
unchanged in each observation.

* **Uniform safety (all starting stores).** In a transition system, an
  extra step s --a--> t is safe iff every strict suffix legal at t is
  legal at s preceded by a. The proof is induction over the suffix.
  Hence one must protect precisely the endpoints of all locally unsafe
  extra steps (`SelectiveResidual.uniform_iff_residual`,
  `uniform_mask_iff`, `least_uniform_sound`, `least_uniform_subset`).
  `SelectiveOperational.actual_uniform_iff` instantiates the result for
  literal wrapper path blocks. The least mask is noncomputable in this
  presentation; finite residual comparison is a separate algorithm.
* **Fixed-store safety.** A witness for an ordinary history records every
  genuine interrupted endpoint, independently of the public word.
  The witness survives exactly when no tag is protected. Strict
  inclusion into ordinary is automatic. Soundness is therefore equivalent
  to hitting the endpoint set of **every** witness for a strict-illegal
  word, not just one representative per word
  (`SelectiveResidual.tagged_iff`, `fixed_mask_iff`,
  `SelectiveOperational.actual_fixed_iff`).
* **Global interaction.** `SelectiveHardness` uses one explicit
  deterministic core transition table, with vertex, edge selector and
  read inputs. Every call terminates in one or two core visits from
  every store. Select edge e: lower stage. Stop a genuine self-feedback
  at either vertex in edge order: advance stage. Completing the same
  feedback restores the previous stage. Read yields true only in the
  high stage. Starting neutral, an unprotected pair gives a four-event
  distinguishing word. If the protected set covers all edges, the
  invariant forbids reaching high and every observed word is strict.
  `finish_terminal`, `positive_routes`, `block_iff`, and
  `sound_iff_cover` are kernel checked. This is a Vertex Cover reduction
  in the explicit native path semantics, not a proof about arbitrary
  rewiring, fixed component vocabulary, or physical parts. The bridge
  from this native table to the shared generic circuit and the ordinary
  quotient is proved by `SelectiveQuotientHardness.quotient_iff_cover`. Fixed start is essential: uniform
  safety uses a unique least mask. No complexity upper bound for succinct
  circuits is asserted.

## Reproducible finite screen

```
python screen.py
python check.py
python alternatives.py
```

All 4,096 total one-site tables with two input locations, two terminal
locations and two retained states, four possible masks, all initial
stores, with inert loops at public locations. Result (minimum mask size):

| | No insulation | One | Two |
|---|---:|---:|---:|
| All tables | 1024 | 2192 | 880 |
| All 2,048 all-completing tables | 448 | 1216 | 384 |

The independent screen constructs literal fresh identity nodes and
determinizes the ordinary NFA for symmetric language inclusion; no
history-length cutoff. It also verifies strict language invariance and
tagged witness hitting equivalence on all 16,384 table/mask pairs; zero
disagreements. The all-stores screen finds zero alternative minimal masks,
consistent with the now-proved abstract least-mask theorem. These counts
are experimental results, not a substitute for general proof. Outputs
are archived alongside scripts.

## Caution and related work

Chung et al., *Gadgets and Gizmos*, arXiv:2612.10147v1, §6.2 explicitly
anticipates diode-protected I/O; Bosboom's thesis §2.3 describes hiding
connected locations and forced continuation. Neither diode protection
nor residual languages are being claimed as our invention. The candidate
research contribution is the exact uniform-versus-fixed-start
characterization under the stated selective transformation, together
with the explicit reduction. A narrow literature check did not identify
an identical theorem, but priority is not established. No paper changed
in this revision.

## Follow-up: closed the operational/ordinary quotient bridge

The following results close the source-level correspondence
obligations, not the mechanical limitations:

* `OperationalQuotient.raw_path_run` and `run_raw_path` prove exact
  arbitrary-endpoint path execution, erasing only tagged stutters.
  `block_iff`, `groups_forward/backward` and `ordinary_iff_observed`
  lift this to complete finite observed histories in the ordinary
  tensor/quotient formulation. Public entries must be injectively
  named; exposed locations must have literal port representatives.
* `wrapper_observed_store` proves that arbitrary observed wrapper target
  stores are still in the image of the original-store embedding.
  `observed_actual_iff` transfers arbitrary-length histories.
  `uniform_decorated_iff` and `fixed_decorated_iff` now establish the
  criteria directly for the ordinary quotient language versus original
  completed histories plus inert public stutters.
* `SelectiveHardnessNetwork.operational_run`, `moved_iff`,
  `strict_iff`, `extra_iff`, and `literal_wrapper_iff` connect the native
  explicit-table reduction to actual generic circuit execution. The
  direct `SelectiveQuotientHardness.quotient_iff_cover` theorem composes
  the whole proof: equality between ordinary selectively wrapped
  quotient language and decorated original completed language, from
  neutral, holds iff protected vertex labels cover every edge.
  Protecting selector/read labels makes no difference to that condition.
  This is a concrete abstract gadget construction, not a new toy
  primitive or a physical universality claim.

### Native example comparison

```
python native_examples.py
```

This reads exactly the four checked repository example certificates,
replays their 14 first-exit claims, and independently compares
the finite languages from every enumerated retained store. For each
example, use first the input labels listed in its claims, then a
deliberately expanded interface exposing all local primitive inputs.
Both tests hold wiring fixed; protection operates on the chosen public
interface. The comparison is about the examples, not the full
published universal computers.

| Example certificate | Starting stores | Claim-interface minimum | All-input-interface minimum |
|---|---:|---:|---:|
| Bickford double-to-switch | 2 | 0 | 0 |
| Pitt geared protocol | 2 | 0 | 2 |
| UMC cross-wired S/L pair | 4 | 0 | 2 |
| Ani S/L | 2 | 0 | 0 |

For Pitt the exposed internal repair entrances (site 0, ports 1 and 2)
are the unique least mask. For the UMC pair, the corresponding S entrances
(site 0, port 0; site 1, port 0) are the unique least mask. In both cases
the one-event violation is an observed entry-to-entry traversal. At the
intended public interfaces, neither has such an exposed stop. This is
why the interface is part of the mathematical object, not simply a
drawing convention. Bickford and Ani here have no internal feedback
in their example tables. These numerical results are operational
finite-model checks using original certificate bytes; not Lean-certified
minimal masks for entire machines or evidence of physical behavior.

### Complexity of the explicit-table decision problem

The exact cost is the number of **protected public input labels**, not
the number of sites in the padded wrapper circuit. Fix a total
deterministic single-core-site transition table with explicit N stores,
n input ports, m output tags, static wires to input or terminal classes,
an injectively named public interface with actual terminal representatives,
and a designated initial store. Given k, ask whether at most k labels
can be protected so that the ordinary quotient equals the decorated
completed-call language.

**Polynomial verifier.** For every initial (public input, store), walk
the deterministic position/store graph until a terminal or first repeated
configuration. There are at most nN internal pairs. Record every
genuine observed endpoint and resulting store, plus inert public loops.
Filtering out protected input endpoints gives the ordinary NFA (all
stores accepting). Recording only terminal endpoints gives the strict
partial DFA, also with every store accepting; its failure sink is
rejecting. For fixed mask, strict inclusion into ordinary holds by
construction. To check ordinary inclusion into strict, walk the product
of an ordinary NFA store and strict DFA store or rejecting sink, starting
at the designated diagonal pair. For every ordinary edge, follow the
same label in the strict DFA; a reachable sink is exactly a rejected
ordinary word. This uses at most N(N+1) product vertices. The table and
recorded transitions are polynomial in explicit size, and so is the
verification. Guess the mask to obtain NP membership. This argument
does not enumerate the powerset of the ordinary NFA.

**Polynomial reduction.** The vertex-cover construction has v+e+1
input labels, v+e+3 output tags, 3e+1 stores and a full transition table
of (v+e+1)(3e+1) rows. Each row is computed directly from the two endpoints
of one edge and the port/state tags, with polynomial bit-size.
The kernel-checked quotient theorem makes feasible masks exactly covers
on vertex labels; selecting additional control labels never helps.
Therefore minimum mask cardinality equals the minimum vertex-cover
cardinality. This proves NP-hardness, and with the verifier NP-completeness,
for the stated explicit-table fixed-start decision problem, even under the
promise that every original call completes within two visits (three after
a selected identity). Vertex Cover NP-completeness is the standard Karp
reduction premise. Lean certifies the semantic reduction and correspondence,
**not a formal complexity-machine encoding or polynomial verifier**.

For uniform safety use the local residual criterion; each possible
extra transition and strict residual is checkable by ordinary finite
product reachability. This computes the unique least mask in polynomial
time in the explicit table. If a strict one-event transition is absent,
the endpoint is dangerous immediately; otherwise compare the strict
residual language at the reached store versus that after the strict
event. No complexity conclusion transfers here to succinct multi-site
networks, a fixed finite primitive library, two-state gadgets, arbitrary
rewiring, multiple marbles, timing or physical mechanics.

An independent referee rechecked the new Lean source with warnings as
errors and found no scoped proof gap. The strongest limitation is that
the reduction uses a single **growing** multi-state, multi-port primitive,
not a fixed toy component. No claim of novelty or physical part
optimality is appropriate before further review.

## Erratum and stronger result (next revision)

The abstract tagged-witness characterization is correct, but the
commentary that one representative per bad word is insufficient
was overly broad for the concrete circuit model. Because a
surviving word's protected input-ending letters must be inert
self-loops, deleting them yields another bad word whose witnesses
all survive. `WordEndpoint.representative_iff` verifies that one
arbitrary witness per bad word suffices **when all bad words are
considered**; `quotient_endpoint_iff` checks the direct word criterion.
The new `label-cut/README.md` records the stronger exact equivalence
with directed label cut, the one-terminal/two-visit reverse
construction, and the exact uniform/fixed-start gap family.
