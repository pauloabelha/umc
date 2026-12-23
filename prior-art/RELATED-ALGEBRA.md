# Related algebra, simulations and mechanized universality

Literature audit, 23 December 2026. The purpose is to distinguish real
prior mathematical results from UMC's narrower engineering and proof
contribution. This is not an exhaustive priority search and does not
claim an absence of unpublished work. No proof has been changed to make
UMC look more original.

## 1. The closest framework: gizmos and deterministic I/O gadgets

[Chung, Demaine, Diomidova, Hendrickson, Hu, Layers, Lynch and Nag,
*Gadgets and Gizmos: A Formal Model of Simulation in the Gadget Framework
for Motion Planning*, arXiv:2612.10147v1 (7 December 2026)](https://arxiv.org/html/2612.10147v1).
The fourth author's earlier [MIT master's thesis, 2021](https://erikdemaine.org/theses/dhendricksonM.pdf)
is explicitly identified as a precursor.

The framework is a direct antecedent, not an incidental analogy:

| Published construction | Relation to UMC |
| --- | --- |
| Defs. 3.6, 3.8: traversal-language object and derivative by a traversal history | Hidden retained state can be understood behaviorally, independently of a particular finite state encoding. |
| Def. 3.10: tensor of independent gizmos | Close to the disjoint-site/product-store structure of `Network.assemble`. |
| Defs. 3.11, 3.12, 3.14, 3.15: connect ports and contract internal paths, restrict to public ports, specify a simulation | Closely related to UMC's physical wiring and first-exit abstraction; not a new general idea. |
| Def. 5.3, especially item 3; Thm. 5.4; Lemma 5.5 | A basis of boundary-to-boundary primitive paths, with no public location in the middle, induces an NFA determining the simulated gizmo. This is especially close to our first-exit contracts and their composition. |
| Thms. 5.8, 5.10 | Universality of certain gadget classes under their simulation notion (regular prefix-closed and reversible respectively). Do not confuse these with a fixed physically extensible stored-program interpreter. |

The distinction is **who decides the next move and what the abstraction
preserves**. A plain gizmo is a set of possible traversals; its operations
allow identification of locations with multiple continuations, and its
equivalence intentionally forgets distinctions in internal realizations.
Our directed deterministic network has precisely one continuation at an
outlet, a partial local transition, and a unique actual execution from a
fixed configuration. A completed transaction retains its primitive visit
count and a typed, physically decoded boundary observation. Neither
positive resource consumption nor deterministic termination is implied
merely by equality of the set of possible completed traversals.

For example, an attempted traversal which dead-ends with no public exit
and one which loops forever internally can both have no successful public
traversal. Equality of completed traversal languages by itself is not
a proof that they exhibit the same liveness, nor does it count crossings.
A category or language model with richer observations could of course
make those distinctions.

**Specific opportunity, with limits:** the authors' [§6.2, Input/output
gadgets](https://arxiv.org/html/2612.10147v1#S6.SS2) places a gizmo-like
account of fully deterministic I/O switching among the outside-the-system
future directions. The same question occurs in the 2021 thesis (§7.3,
printed p.83; see the heading
*Input/output gadgets*). This does not establish that the question is
still open across all research. It establishes that the particular
2026 framework does not claim to close it. A deterministic compositional
extension with a proved connection to the authors' operations would
be a meaningful research target. The current UMC record types and
instances do not alone establish that connection.

[Ani et al., *Trains, Games, and Complexity*, §1.5 and Thms. 2.7,
2.9/Cor. 2.10](https://arxiv.org/html/2005.03192v2) already provide a
deterministic branchless I/O-gadget simulation notion and a universal
basis containing our S/L primitive. UMC must keep that credit, even if
it strengthens the verification and resource accounting.

## 2. Feedback, machine state and the first-exit abstraction are older

[Katis, Sabadini and Walters, *Feedback, trace and fixed-point
semantics*, RAIRO 36(2), 181–194 (2002)](https://www.numdam.org/item/ITA_2002__36_2_181_0.pdf).

- Def. 2.2 gives a monoidal category with feedback, including
  naturality, iteration/vanishing and superposition laws. Def. 2.4
  constructs `Circ(C)`; Prop. 2.5 supplies its feedback operation.
  Prop. 2.6 characterizes its freeness. Prop. 2.7 adds the yanking
  law to obtain a traced category, and Def. 2.8 defines a semantics
  sending feedback to trace.
- §3.1 identifies maps A×U → B×U with deterministic Mealy automata.
  This already abstracts stateful I/O components and serial composition.
- §3.2 discusses Elgot automata with a next-state map A+U → B+U.
  Their ordinary partial-function semantics returns a terminal output
  after a finite path with proper intermediate states in U. This is
  the same core first-exit idea, long before UMC.

UMC's `Common.FirstExit` is thus a specialized mechanized form of a
standard sequential semantics; `Network.transaction_compose` is route
concatenation. An extra cost and readiness condition is not a new
general category of feedback, and no categorical universal property
has yet been derived here. A productive distinction would be retaining
exact physical visit count instead of quotienting away internal delays.
To claim a genuine new algebra one needs explicit morphisms,
identities and composition, and laws showing which observations and
costs survive hiding and rewiring. In particular, an equality ignoring
internal visits cannot preserve exact visit count in general.

## 3. Relational compiler refinement and Lean universality are precedents

The general relational proof idea is not new either. [Lynch and
Vaandrager, *Forward and Backward Simulations I: Untimed Systems*,
Information and Computation 121, 214–233 (1995)](https://groups.csail.mit.edu/tds/papers/Lynch/IC95.html)
systematically develops simulation techniques. [CompCert's
mechanized Smallstep development](https://compcert.org/doc/html/compcert.common.Smallstep.html)
uses multistep forward/backward simulations, including non-stuttering
plus simulations, and conversion of appropriate forward simulations
into backward simulations. The choice to use a relation rather than
one canonical encoded state is consequently established methodology.

### Mathlib

[Mathlib.Computability.TuringMachine.Config](https://leanprover-community.github.io/mathlib4_docs/Mathlib/Computability/TuringMachine/Config.html)
and
[Mathlib.Computability.TuringMachine.ToPartrec](https://leanprover-community.github.io/mathlib4_docs/Mathlib/Computability/TuringMachine/ToPartrec.html)
already mechanize the connection between partial recursive functions and
Turing machines. In particular:

* `Turing.ToPartrec.Code.exists_code` constructs a suitable code
  program for each fixed-arity partial recursive function.
* `Turing.PartrecToTM2.tr_respects` relates the abstract code execution
  to TM2 machine steps.
* `Turing.PartrecToTM2.tr_eval` equates evaluation of the initialized
  TM2 machine with the encoded output of partial recursive code.
  `tr_supports` handles finite control support.

Thus formal proofs of universality-related machine correspondence and
exact halting/output behavior in Lean are plainly prior art. These
particular modules need not provide a physical switch network to make
their computation claims.

### Wolfram Institute UniversalityDB

[UniversalityDB](https://github.com/WolframInstitute/UniversalityDB)
is a particularly direct Lean precedent for a graph of machine
simulations. Checked its default-branch recursive tree
`edc872942c0df1b1bf2d9b0b6e4a325d1143ee13` through the GitHub tree API
(138 entries, untruncated, 20 Lean files). The machine directories list
Turing machines (including bi-infinite), elementary cellular automata,
generalized shifts and tag systems. No Lean file is named for marble
runs, Turing Tumble, Bickford, Pitt, or I/O gadgets. This is a
tree-inventory finding, not a proof that no such Lean development exists
elsewhere.

[ComputationalMachine.lean](https://github.com/WolframInstitute/UniversalityDB/blob/main/Lean/ComputationalMachine.lean)
uses a configuration type and partial deterministic next-step function;
`iterationStep_add` is effectively our `Common.run_append`.
[SimulationEncoding.lean](https://github.com/WolframInstitute/UniversalityDB/blob/main/Lean/SimulationEncoding.lean)
defines `HaltingSimulation`, `Simulation`, `SimulationEncoding`,
and a composable spatial/temporal `Overhead`. Its `Simulation.compose`
and `Simulation.halting_preserved` prove that a source run can be
lifted and source termination preserved.

A **specific difference in the published generic record**, without
criticizing the stronger concrete edges it may contain: its
`Simulation.commutes` permits zero target steps, and `halting`
requires only that a source halt imply an eventual target halt.
A constant encoding into a single already-halted target configuration
satisfies these two abstract obligations: select zero target steps for
each source move and note the target is halted. Thus this record alone
cannot imply meaningful output preservation or even nonzero execution.
`SimulationEncoding` additionally requires a decoder at simulated
endpoints but does not itself require a global encode/decode round trip
or exact first boundary. These are reasons to keep UMC's stricter proof
contract for physical demonstrations, not grounds to say that the
registered UniversalityDB proofs are incorrect. A concrete proof may
prove more than its exported record.

[Edges.lean](https://github.com/WolframInstitute/UniversalityDB/blob/main/Lean/Edges.lean)
registers elementary cellular automata relationships, Turing-machine /
generalized-shift translations, the Cook-style tag/cyclic-tag bridge,
and the chain to the Wolfram small machine. The theorem
`edge_CockeMinskyChain` is explicitly conditional on the Cocke–Minsky
and Smith bridges. [ProofIntegrity.md](https://github.com/WolframInstitute/UniversalityDB/blob/main/Wiki/Concepts/ProofIntegrity.md)
already advocates source-locked goals, no hidden hypotheses, dependency
audits, kernel replay and external cross-validation; it tracks open
proofs, and its policy permits certain native evaluations. This is a
close precedent for the *method*, not proof that its specific audited
edges are all unconditional or independently rebuilt by us.

## 4. What the present UMC adapters actually contribute

The code in this directory layers the following explicit obligations on
native ideal mechanisms. It borrows standard verification ideas and
applies them to a particular deterministic port network domain.

| Local declaration | Exact contribution and boundary |
| --- | --- |
| `Common.FirstExit` and `Common.Simulation` | Each source move realizes a positive finite crossing sequence with no premature ready checkpoint, bounded cost, and related final state. No vacuous zero-step simulation. |
| `Observable.Refinement`, `reflect_ready`, `observation_iff` | Determinacy plus the first-exit property gives reflection of every reached ready state and equivalence of typed observable results. It is conditional on supplied relations, endpoint observation agreement, and stopped-state behavior. |
| `MemoryFamily.Family`, `every_finite_prefix` | Every finite source prefix is implemented on every sufficiently large finite member, whose loader uses only extent and initial configuration. This is not an actual infinite board. It requires instance-specific local proofs and a finite extent function; the generic result does not guarantee a mechanically uniform design by itself. |
| `MemoryFamily.Widening`, `literal_extension` | A checked embedding preserves old microsteps wherever the declared surviving-domain condition holds. This stronger, count-preserving relationship is not needed for merely reproducing the same macro output. |
| `Certificate.check_sound`, `check_complete`, `ExternalCertificates` | Executable finite transition tables, static wires, unique local transition, complete state and exact first exit; negative cut control. The kernel authenticates a finite ideal trace, not geometry, energy or an arbitrary unbounded proof. |

The native adapters provide the evidence that this vocabulary is
genuinely shared rather than a definition tailored to one construction:

* Bickford: `BickfordObservable.refinement` decodes retained ring
  state and distinguishes successful halt from a width overflow;
  `BickfordMemoryFamily.family` and `literal_extension` preserve
  the reconstructed native finite primitive/wire execution. This
  remains our reconstruction, not the original unrecovered 2014 netlist.
* Pitt: `PittObservable.refinement` handles the safe-domain protocol
  and typed halt readout, while `faults_unobserved` rejects fault
  states as successful output. `PittMemoryFamily.family` and
  `literal_phase_extension` account for finite prefixes and a phase
  extension law. Protocol phases are not individual gear crossings;
  the complete single-hopper implementation is still distinct.
* UMC: `UMCObservable` obtains ready checkpoints by tracking actual
  source event boundaries of the existing ideal primitive graph.
  The `exact_observation` declarations describe the native ideal
  execution and the bounded overflow observation. They do not certify
  physical S/L contacts. This comparison must keep the original
  UMC universality proof unchanged rather than introduce a common
  source oracle into the target.

The domain can attach distinct capacity, depletion or failure labels
where the native model actually exposes them. An observer that returns
none for multiple failures cannot prove those failure types are
distinguished. Do not silently upgrade the scope of `observation_iff`
to every imaginable fault or arbitrary off-invariant initialization.

## 5. Recommended paper claim and decisive next proof

**Not defensible:** the first formal gadget algebra; the first use of
first-exit semantics, feedback, relational refinement or Lean to
prove computational universality; the first universal deterministic
switch vocabulary; the first one-marble computer.

**Defensible candidate:** a certificate-backed, constructive refinement
method for deterministic single-token I/O networks, evaluated on
independent marble-computation designs, with explicit reusable
boundary contracts, resource units and uniform finite-memory
extensions. Show the actual reductions and state invariants. Then
establish an exact same-source comparison of primitive sites,
crossings, tape extension and initialization. Neither count protocol
phases as mechanical crossings nor compare different bases without
a costed translation.

For a theoretical contribution, prove the *deterministic* compositional
law absent from this comparison rather than just add terminology:
derive a closed operation on deterministic I/O transactions and their
primitive networks; prove that substitution into any admissible
branchless context preserves first-exit traces and typed observations,
including feedback and dead-end behavior. State what happens to
costs and divergence. Map the resulting interface to the 2026 gizmo
construction when its hypotheses apply, and exhibit a small
counterexample separating the unrestricted relation/port language
from deterministic execution. A translation proof plus the explicit
scope of `Gadgets and Gizmos` §6.2 would establish a meaningful
connection, not automatically a resolution of every question there.

For the concrete UMC paper, the linear `20n+1` S/L-site upper bound
remains a sharper candidate because it concerns a specific construction.
A costed flattening of the competing generic Ani expansion and Bickford's
reconstruction, or a lower bound for a carefully delimited class,
would strengthen that claim. The independent Lean and simulation
receipts, failed interventions, and honest physical boundary would
make this a credible contribution even if the surrounding mathematical
algebra is familiar.
