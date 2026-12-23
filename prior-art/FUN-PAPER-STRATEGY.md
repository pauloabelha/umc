# Publication strategy for FUN with Algorithms

**Basis:** six actual papers in the FUN proceedings (2018–2026), examined
from LIPIcs publisher PDFs/HTML, including their problem statements, core
construction arguments and qualifications. This is an editorial and
scientific comparison, not an acceptance prediction or a priority proof.
No paper language is reused in the proposed manuscript.

## 1. Venue standard

The [FUN 2026 call for papers](https://fun2026.limos.fr/cfp/) explicitly
requires originality and scientific significance alongside surprise,
elegance or amusement. Submissions were unrestricted in overall length,
but the first ten pages had to explain results, motivation and impact
independently. The proceedings limit was twenty pages excluding title
page and bibliography, including appendices and figures. These are
**historical 2026 requirements**, not a verified future CFP.

The following papers have 15–23 proceedings pages including front matter,
references and any appendices. Their scientific style is not a tutorial.
They tell the reader exactly which problem was previously open, which
complication now disappears, and why the construction satisfies the
stronger restriction. Their diagrams are proof objects, not ornaments.

## 2. Six exemplars, with actual published claims

### 2.1 A new class boundary

**Demaine, Grosof, Lynch and Rudoy, 2018.**
[Computational Complexity of Motion Planning of a Robot through Simple Gadgets](https://doi.org/10.4230/LIPIcs.FUN.2018.18),
21 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol100-fun2018/LIPIcs.FUN.2018.18/LIPIcs.FUN.2018.18.pdf).

The paper defines state/location transition graphs (§1.1), local state
changes and graph connections. It narrows its classification to reversible,
deterministic one- or two-state gadgets with up to four matched locations,
plus branching hallways. It establishes PSPACE-completeness for nontrivial
four-location types and polynomial algorithms for simpler systems, not
just a new hardness reduction. Theorem 3.2 establishes a common 3QSAT
reduction; later simulation lemmas transfer hardness by constructing
crossovers and locks. The taxonomy explains why variants matter.

**UMC lesson:** a precise model and a class boundary are stronger than
a new physical appearance. Their robot can choose a hallway; our token's
output has a unique fixed continuation. Finite reachability complexity
is not unbounded Turing universality.

### 2.2 Strengthening an existing result by removing an assumption

**Ani, Bosboom, Demaine, Diomidov, Hendrickson and Lynch, 2021.**
[Walking Through Doors Is Hard, Even Without Staircases: Proving PSPACE-Hardness via Planar Assemblies of Door Gadgets](https://doi.org/10.4230/LIPIcs.FUN.2021.3),
23 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol157-fun2021/LIPIcs.FUN.2021.3/LIPIcs.FUN.2021.3.pdf).

Doors powered earlier hardness proofs; the new contribution is
classification under planarity (port order matters), eliminating a need
to separately assume crossover availability. Their model lies beyond the
previous reversible deterministic classification (§1). Section 2 derives
self-closing-door simulations; Theorem 2.3 chains local constructions,
and §3 extends them to planarity, with exceptions. Figure 6 labels doors
and ports used in the proof of Theorem 3.1. Later game applications follow
from this foundation.

**UMC lesson:** the new fact may be that a known capability survives a
previously absent restriction. State this before the examples. A known
primitive is not a new universality theorem.

### 2.3 Universality under a meaningful new restriction

**Churchill, Biderman and Herrick, 2021.**
[Magic: The Gathering Is Turing Complete](https://doi.org/10.4230/LIPIcs.FUN.2021.9),
19 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol157-fun2021/LIPIcs.FUN.2021.9/LIPIcs.FUN.2021.9.pdf).

The theorem concerns deciding the result of a game with all remaining
moves forced. It completes earlier simulations requiring conditions on
player behavior. Ordinary legal game operation and standard-sized legal
decks matter; the forced winner corresponds to halting, whereas an
endless deterministic loop produces a draw. The introduction states the
theorem and prior work; §2 gives encoding conventions, §3 outlines the
reduction, §4 gives the construction, §5 discusses consequences and open
problems; appendices provide rules and a legal deck. The authors do not
infer a full classification of optimal strategic play.

**UMC lesson:** establish no hidden player/controller choices, where
information lives, and the distinction among halt, divergence and failure.
A real-kit claim needs analogous concrete compliance evidence, currently
absent for UMC's universal assembly.

### 2.4 A follow-up to an already universal construction (closest editorial precedent)

**Yin and Churchill, 2024.**
[A Programming Language Embedded in Magic: The Gathering](https://doi.org/10.4230/LIPIcs.FUN.2024.31),
19 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol291-fun2024/LIPIcs.FUN.2024.31/LIPIcs.FUN.2024.31.pdf).

They do not claim Magic's universality as new. They identify concrete
limitations: earlier optimized 1+1 computation needed 3,958,876,878 game
cycles, and output extraction was awkward. Their new microcontroller
supports a twelve-symbol program language, generally one game-turn cycle
per instruction. Sections 2–5 progress from architecture, language and
implementation to a worked instruction; appendices supply example
programs (including factorization and Collatz), card setup and a legal
deck. The improvement is programming, operational cost and useful output,
not computing a previously uncomputable function.

**UMC lesson:** this answers "someone did it first." An improved
compiler/interpreter with verified operational gains can be publishable.
Their comparison uses commensurable units (turns). UMC must not compare
Bickford primitive/wire events, Pitt hopper phases and UMC S/L contacts
as if they were elapsed time.

### 2.5 Explicit resource idealization and a concrete numerical bound

**Abel and Hendrickson, 2024.**
[Baba Is Universal](https://doi.org/10.4230/LIPIcs.FUN.2024.1),
15 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol291-fun2024/LIPIcs.FUN.2024.1/LIPIcs.FUN.2024.1.pdf).

The authors credit demonstrations and an infinite-board result. They
expose actual game limits on co-located items and total objects (§1.3),
define a modified Unlimited Baba is You, and use a different unbounded
resource: object stacks in a fixed area. Theorem 1 constructs a particular
universal counter machine on an 8×17 level, encoding inputs/outputs by
object counts. The exact geometry, model qualification and U22 machine
make the result testable. Undecidability corollaries follow.

**UMC lesson:** label idealization in the theorem, not just a disclaimer.
Potentially unbounded tape is not one universal finite build. UMC's fixed
1,666-site cell and parametric 20n+1-site direct cell are promising precise
numbers, but exclude passive transport; no physical qualification follows.

### 2.6 Current proceedings example of surprising computational power

**Oka, 2026.**
[Turing Completeness of GNU find: From mkdir-Assisted Loops to Standalone Computation](https://doi.org/10.4230/LIPIcs.FUN.2026.36),
16 pp. [Full paper](https://drops.dagstuhl.de/storage/00lipics/lipics-vol366-fun2026/html/LIPIcs.FUN.2026.36/LIPIcs.FUN.2026.36.html).

Definition 1 fixes a fresh workspace and pre-specified commands; every
executed binary must belong to the advertised set. Definition 2 permits
unbounded filesystem capacity and path depth, but bounded names.
Theorem 3 reduces tag systems; Theorem 5 uses a two-counter machine with
GNU find 4.9.0 or later alone. Another construction removes regex
backreferences. Each depends on implementation properties with version
and standard limitations explicit. Appendix B provides runnable examples
and an archived software artifact. BSD/POSIX behavior is not presumed.

**UMC lesson:** define allowed primitive actions and prohibit external
computation; expose the resource assumptions; separate theorems for a
fixed stored-program interpreter and table-specific compilation. Tiny
test programs are publication-quality sanity checks, not a replacement
for a reduction.

## 3. A sharper object than another universal toy

### Recommended primary title

**Directed Deterministic Gadgets: Language Semantics and Certified Composition**

The interesting object is a deterministic stateful network whose local
I/O histories admit independent tensor interleaving and strict directed
contraction, exactly corresponding to operational hiding, and whose
components can be replaced under fixed wiring by certified implementations.
The three independently studied marble constructions demonstrate that this
proof discipline applies beyond an invented example. An alternative more
playful title is **When the Marble Returns: Directed Gadgets and Certified
Composition**; I prefer the technical title for unambiguous discoverability.

If narrowed to the UMC constructions and a matched resource study:

**Universal Computation in Directed Switch Networks with Linear-Size Tape Cells**

Use linear-size only with a defined unit (20n+1 S/L-site upper bound per
binary tape square). This is not a linear bound on all physical parts or
running time. Why the result adds knowledge beyond prior simulations must
be established; Bickford's native scalable ring could also lead to a
linear-size construction under its basis.

Avoid "A Universal Algebra of Mechanical Computers", "First
Machine-Checked Universal Marble Computer", or "The Simplest Universal
Marble Run": none is established at that generality.

### Original abstract skeleton (conditional on exact manuscript scope)

A stateful switching network can compute by directing a token through
local components whose retained states change on traversal. We study the
deterministic input/output case, in which each completed traversal selects
one fixed continuation. We characterize its successful input/output
histories by prefix closure and functional next outputs. We define an
independent tensor of local history languages and strictly directed
contraction by fixed wiring, and prove exact equality with the exposed
operational traversal language. We then show that replacement by a locally
verified implementation preserves completed boundary outcomes under arbitrary fixed directed wiring,
including feedback. The proof requires verified finite first-exit traces
for defined crossings and absence of a public exit for undefined crossings.
We compare two earlier marble-computation constructions with a third
switch network by reconstructing their native transition systems and proving
common observation and finite-memory-extension results, without identifying
their distinct event costs. As a further application, the third system has
a direct binary Turing-machine compilation using 20n+1 stateful switch sites per tape
square and a fixed stored-program construction. The principal ideal
transition and simulation results are mechanized in Lean. We separate
these results from mechanical realization, power, and finite-board
exhaustion.

**Do not paste blindly.** Substitution uses a checked hierarchical
dispatch/commit model. The direct/fixed UMC results may be presented as
framework examples only where their actual connections are established.
Pitt's native ideal hopper-phase proof is not a flattened primitive
network or complete single-hopper implementation. No first-ever claim.

### Claims and missing work

| Claim | Checked project status | Honest framing |
|---|---|---|
| Typed input/output, deterministic local crossing, fixed output continuation | Network; IOLanguage | Restricted directed model, not invention of Mealy machines. |
| Prefix-closed successful histories have functional next output; history-state realization | IOLanguage.next_functional, realize_language | Behavioral representation may be noncomputable; not executable hardware synthesis. |
| Strict I/O histories violate unrestricted self-loop insertion | IOLanguage.not_unrestricted_selfloop | Separates this model from unrestricted gizmo axiom, not a refutation of that framework. |
| Hiding/equivalence under branchless wiring | DirectedWiring.hidden_iff, hidden_equivalent | External successful traversals and related residual state; internal deadlock/divergence may have identical completed histories. |
| Exact language-only tensor/directed contraction vs operational hiding | LanguageTensor.tensor, Routed, hidden_trace_iff, public_language_iff | Independent site-wise projected histories plus legal fixed-route blocks exactly characterize all finite public histories; strict directed analogue, not unrestricted quotient or full open question. |
| First-exit contextual substitution including feedback; negative no-exit obligation | Substitution.crossing, undefined_no_boundary, context_iff; DirectedGizmos.positions_iff | Boundary reachability under certified contracts, hierarchical event cost including dispatch and commit. |
| Common observation/reflection and finite-memory families for three examples | Observable, MemoryFamily and native instances | Bickford reconstruction, Pitt phase model, actual UMC ideal graph; each observer retains different labels. |
| UMC direct/constant interpreter | Direct.universal, Direct.footprint; Seven.universal, Seven.finite_universal | Direct 20n+1 sites/cell; fixed 1,666 sites/four-symbol cell. Counts exclude passive transport. |
| Collision-qualified universal kit, inventory minimality | Open | Not findings. |

The closest abstract antecedents are [Ani et al., Trains, Games, and
Complexity](https://arxiv.org/html/2005.03192v2) (§1.5, Theorem 2.9,
Corollary 2.10, Figure 3(e)) and [Chung et al., Gadgets and Gizmos,
arXiv:2612.10147v1](https://arxiv.org/html/2612.10147v1) (Defs. 3.11–3.15,
Theorem 5.4, §6.2). Ani establishes the relevant deterministic I/O
primitive and generic simulation. Chung develops broader traversal-language,
wiring and simulation semantics and explicitly raises deterministic I/O as
a further direction. Standard sequential feedback, automata and relational
simulations also precede UMC; [RELATED-ALGEBRA.md](RELATED-ALGEBRA.md)
documents these.

**Current strongest abstract result:** LanguageTensor.public_language_iff
provides the operational/language correspondence for independent tensor
and strict directed contraction: a finite public history is realizable iff
it expands into fixed-wire routed blocks whose local projections are legal.
The definition is genuinely language-only and does not call the executor.
The strict embedding excludes unrestricted self-loops, so this answers a
restricted formulation of deterministic I/O operations, not equivalence
with every published gizmo operation or the full §6.2 open direction.

**Strongest remaining result for the abstract manuscript:** compare the
restricted operations rigorously to prior gizmo operations on their common
domain (or prove a stronger categorical universal property with explicit
restrictions), or give a constructive, effective certificate theorem
beyond familiar behavioral arguments.
Prefer an explicit finite-model algorithm and bound (testing fixed-gadget
residual equivalence and/or deciding whether a finite implementation satisfies
an I/O contract), or a costed flattening theorem identifying hierarchy
events with actual flat primitive counts. Show a counterexample
distinguishing an unrestricted simulation assumption.

**Strongest missing result for the concrete manuscript:** flattened,
same-source resource comparison with Bickford's reconstructed shared-state
ring and Ani's generic I/O expansion. Include primitive translation costs,
initialization, ports, passive wires/returns, storage growth, and distinguish
visits from wall-clock performance. Alternatively prove a meaningful lower
bound for a carefully delimited compiler class. A matched cost improvement
or new restriction justifies a result even where universal power is known.

## 4. Recommended paper structure

Use LIPIcs style. Target the following front ten pages, then adjust to the
applicable CFP. Do not begin with a long derivation of elementary gates.

| Part / indicative pages | Reader learns | Proof object |
|---|---|---|
| 1. Introduction/prior work, 1.5 pp | Known switch, previous machines, exact unanswered question. State 2–3 main theorems. | Scope, references, summary theorem table. |
| 2. Deterministic I/O model, 1.5 pp | Input/output, private retained state, crossing vs output, fixed wire, positive first exit, undefined. | Directed port graph and native small step, no oracle. |
| 3. Directed languages, tensor/contraction and substitution, 2–3 pp | Independent histories, lawful routed blocks, why matching a table alone is insufficient. | Characterization, public_language_iff, residual/hidden equivalence, first-exit/negative obligations and contextual theorem. |
| 4. Marble constructions, 2 pp | Same read/write problem in three mechanisms; continuation/reset matter. | Bickford ring, Pitt query/compute, UMC S/L mark; native invariant tables. |
| 5. Machine simulation, uniform extension, bound, 3 pp | How fixed/direct constructions differ, why composition is computationally productive. | Ordinary transition, halt/readout, memory family, 20n+1 and fixed-cell theorems. |
| 6. Artifact, limitations, 1–2 pp | What is checked, exactly what remains open. | Command, theorem map, negative controls. |
| Appendices | Complete local tables, examples, technical proofs, artifact map. | Kernel certificates and circuit listings. |

The first ten pages should be independently intelligible even if complete
proofs and construction tables are longer. Appendix or a separate
educational companion can provide the Boolean gates, adders and counters
tutorial. It should not displace the research question on page one.

## 5. Figures and theorem sequence

1. **Model.** Draw one actual two-inlet primitive with both old/new-state
   cases, output wires, typed terminal labels and retained memory distinct
   from token. Cite Ani's earlier primitive, not a new discovery.
2. **Tensor and contraction, then substitution.** A two-site history
   interleaving is restricted by fixed wire routes; project onto each site
   to check legal history and show the resulting public trace. Then show
   identical macro output but different native traces.
   Show a feedback context with explicit dispatch/commit route events.
   A cut internal wire blocks a completion. Distinguish blocked and endless
   internal executions without equating their physical behavior.
3. **Same-problem triptych.** Bickford cyclic copies and caller search;
   Pitt geared state and query-triggered compute; UMC local caller-return
   marker and destructive write. Label where each caller identity and bit
   resides, in path, retained state or trigger.
4. **Cell and tape proof.** Cell interface, initial blank, ordinary
   write/move, halt and capacity exit. Expand a call to actual native
   visits with invariant and unchanged neighbors.
5. **Fixed/direct compiler.** Distinct constructions and resource table;
   fixed program inscription/data/uniform blank region, and why only fixed
   interpreter's graph is independent of source table.
6. **Evidence matrix.** Separate theorem, finite certificate, simulation,
   instrumented mechanical trial and physical qualification. A perspective
   drawing is not mechanical qualification, and a protocol phase replay is
   not a primitive-contact count.

Theorem sequence: functional history characterization → independent tensor
and directed contraction correspondence → primitive law and first-exit
local contract → contextual substitution and negative no-exit → ordinary
machine step and typed readout → uniform extent/literal widening → bounded-cost compiler →
fixed stored-program result. Cite exact Lean declarations in short
footnotes or machine-readable theorem map rather than transcribing many
internal lemmas. A reader must never be asked to believe a claim solely
because Lean builds.

## 6. Reviewer-style decision

The scope fits FUN closely. Previous proceedings show that theoretical
playful systems, strong explicit idealizations, and improved universal
architectures belong there. They do not show that every interesting
simulation or checked reconstruction is publishable. The strongest
paper has an explicitly new theorem surviving the closest prior-art
audit, and a reproducible construction explaining why.

I prefer the restricted directed-I/O language model, its exact
tensor/contraction correspondence and certified compositional theorem,
with three marble systems as independent examples and UMC's fixed/direct construction as capstone. Earn the missing
effective/comparative theorem above to make it a substantially stronger
FUN candidate. Until then, a narrowly stated construction paper is more
defensible than a sweeping algebra claim.
