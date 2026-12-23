# Paper closure: separate mathematical, mechanical, and communication work

Working title (not a submitted manuscript): **Directed Deterministic Gadgets: Language Semantics and Certified Composition**.

The claim should determine the title, not the reverse. A broad title about
universal computation would obscure published Bickford/Pitt/Ani work.
Do not advertise a complete solution to an open problem, a new general
automata theory, minimal components, or a physically built universal
machine without the corresponding evidence.

## Track 1 — Convergence of the universality proofs

**Checked.** The same relational observation theorem and extensible-memory
family theorem are instantiated by the ideal reconstructed Bickford board,
Pitt's native query/compute protocol, and the existing fixed-line UMC
universal interpreter. All three export suitable actual UniversalityDB
simulation records. The UMC fixed-line construction uses the actual native
graph, not a new program simulator disguised as one. Its arbitrary-program
corollary uses the existing source decoder and uniform finite signed window.

**Additional checked result:** the independent Direct compiler now has a native first-exit adapter. `DirectObservable.original_universality` recovers the original universal compiler theorem through the same observation theorem; see DIRECT-OBSERVABLE.md.

**Close next.**

- Keep distinct observation types and state what they decode. Bickford
  reports head and tape; Pitt also reports source state. The common
  projected comparison agrees on real tape/head, not a hidden register.
- Independently review the new Direct compiler first-exit proof, including its cut-return graph, exact reconnection, and same-square correction invariant.
- State Bickford's inaccessible 2014 netlist and our independent
  reconstruction honestly. The Pitt source proves an extensible
  Turing Tumble construction; our checked alternating phase protocol
  does not yet independently qualify the final integrated single-hopper
  exercise or physical gearing.
- Independent review: reproduce the lock and clean build, inspect theorem
  types, check output reflection, blank extension and cut cases, and
  compare executable descriptions rather than only proof term counts.

Deliverable: a one-page precise theorem map from primitive semantics to
the final fixed-graph universality theorem, with source, theorem name,
premises, and evidence.

## Track 2 — Deterministic gadget simulation question

**Checked restricted theory.** Prefix-closed functional I/O traversal
languages and residual-state realization, directed tensor as shuffle via
per-side projections, deterministic routing/hiding and context
equivalence, certified native-substitution theorem with no-exit condition,
and external boundary behavior preservation. No unrestricted location
quotient or self-loop insertion is quietly added.

The 2021 [Hendrickson thesis, §7.3](https://erikdemaine.org/theses/dhendricksonM.pdf) and expanded December 2026 [Gadgets and Gizmos, §6.2](https://arxiv.org/html/2612.10147v1#S6.SS2) pose deterministic I/O as a future formalism question. The
existing literature already includes abstract feedback, first exit,
generic machine simulations, and universal switching gadgets. Our
restricted results are potentially relevant, but the burden is a precise
language-level characterization and composition correspondence rather
than declaring the question solved.

**Close next.**

- **Checked:** `LanguageTensor.public_language_iff` establishes independent language-only composition by product and directed route-block contraction, exactly equivalent to external operational histories. The admissible quotient bridge is also checked in DirectedQuotient.lean: actual equivalence classes with at most one inlet map to deterministic routing; arbitrary static wiring has a canonical class inverse. Ordinary unrestricted gizmo language conservativity remains distinct.
- Map the exact Ani I/O model into this algebra with total transition
  assumptions and distinct public ports stated. Explain where the
  partial composite cannot satisfy totality (e.g. internal cycle).
- **Checked supporting results:** Progress.lean proves exact completion/blockage/divergence trichotomy; finite reachability cover provides bounded classification and checkable lasso, never a halting oracle. Distinct exposed labels (halt, capacity, faults) remain external interpretations. FiniteResidual.lean characterizes finite realizability by distinct reachable residuals, includes certified executable table and exact two-state toggle. Neither finite-state residual equivalence nor arbitrary synthesis is assumed decidable.
- **Checked:** ChungCompatibility.quotient_projection proves actual original gizmo tensor and quotient after embedding with inert self-loops, restricted to strict public input→terminal histories, agrees exactly with directed operational execution for at-most-one-inlet equivalence classes. Genuine state-changing projected self-loops are retained. Not equality of unrestricted whole language or preservation of all goal, deadlock, energy or timing conventions. Internal re-entry into an exposed input is allowed; not the stronger original basis condition.
- **Checked:** ExecutableHiding.finite_hidden_eq makes classical hiding executable by a finite cover of complete configurations and the actual primitive step. No oracle or bounded check presented as general halting.
- Independent critical review against Chung, Katis et al., Mathlib,
  CompCert and UniversalityDB. Novelty is not established merely because
  a Lean formulation is new to this repository.

Deliverable: a formal definition/theorem/negative example sequence which
answers the precise restricted research question.

## Track 3 — Fair resource comparison

On the same three-state unary-erasure input, native executable proofs
report 405 UMC Direct primitive S/L crossings, 315 Bickford reconstructed
double-switch crossings plus 19 explicit wire events, and 24 Pitt protocol
phases plus 10 marble releases. They produce the same tape and head
outputs under the common projection. Those units are not equivalent.
The UMC Direct footprint bound is 183 switches for three cells, excluding
transport; Bickford uses 108 native double switches for those cells.
A double switch can be represented by two S/L sites, and a single
double switch with merged exits realizes an S/L. These local equivalences
do not by themselves establish a global minimum, a physical cost, or a
better compiler in every basis.

**Close next.**

- **Checked for the representative unary-erasure example:** literal expansion of 108 reconstructed Bickford double sites to 216 S/L sites and 315 to 630 actual crossings. The UMC Direct graph uses 183 S/L sites and 405 crossings. All concrete traces checked; order reverses in double-switch basis. No global minimality claim. Extend to other source families and Pitt with comparable units.
- Count passive wiring, transport, supply and initial setup separately;
  report theoretical bounds apart from collision/mechanical evidence.
- Choose at least one source program family, rather than overfitting one
  unary example. Predeclare state/symbol arity, tape use and stop convention.
- **Checked parametric comparison:** ResourceBounds.lean proves exact ordinary/halt-preserving local crossing costs and aggregate profile formulas. S/L literal Bickford: changed 18n+16, unchanged/halts 36n+32; UMC Direct at state index q: 25+20q and 60+40q. Strict UMC dominance fails at some states for n≥6 and n≥4 respectively; actual native witnesses checked. Renumbering states affects UMC crossings. This is a delimited comparison, not a general lower bound.

## Track 4 — Mechanical evidence, a separate gate

The repository's ideal UMC universality theorem is verified, but no
physical-universality claim. Static interlock or lift budgets do not
establish repeatable operation. Existing collision receipts concern
specific modeled mechanisms. A defensible theory-paper framing can
explicitly idealize the physical system, rather than wait for a
fictional complete hardware build; actual kit feasibility, source of
energy, dimensions, tolerances, and negative-control trials strengthen
the demonstration if obtained. Do not imply mechanical validation from
the Lean proofs.

## Track 5 — Actual FUN paper style and reproducibility

Read accepted FUN papers in the neighboring research area, not generic
publication advice. Extract their theorem-centered introductions, explicitly
defined resource models, comparison to existing constructions, concise
lemmas, worked examples, and transparent limits. A scientific paper's
main contribution and prior-art relationship should be evident from its
abstract. Use original phrasing; do not imitate authors' prose verbatim.

A first scientific manuscript is drafted in PAPER-DRAFT.md; it is not submission-ready until independently reviewed. Three vector proof figures show native bases, directed contraction and shared checkpoints. Prepare the paper around the strongest independently verified theorem rather than an encyclopedia of old gates:

1. Problem and precisely scoped contribution.
2. Directed I/O language and wiring definitions; concrete motivating figure.
3. Certified substitution theorem, counterexamples, and relation to gizmos.
4. Three source-faithful native constructions and their shared refinement.
5. Uniform memory and exact halt/output theorem, and one same-task comparison.
6. Limitations, formalization, runnable certificate reproduction, physical
   qualification and next work.

A separate educational companion can show gate-by-gate mechanics. The
scientific review submission must first make the new theorem and assumptions
unmistakable. Use the pinned upstream simulation interface and the independent
namespace/dependency audit as artifact evidence, not as claims of novelty.
