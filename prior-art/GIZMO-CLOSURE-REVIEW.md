# Review: deterministic I/O language algebra and the gizmo open direction

**Later verified results (23 December, subsequent to the original review):**
`LanguageTensor.public_language_iff`, `DirectedQuotient.class_execution_iff`
and `ChungCompatibility.quotient_projection` now establish the precise
directed composition, admissible routing classes, and strict projection
of the original unrestricted tensor/quotient respectively. The latter
recovers successful public I/O histories under the unique-inlet condition,
not the unrestricted whole language. See CHUNG-COMPATIBILITY.md and
PAPER-CLOSURE.md for exact scope. FiniteResidual and Progress additionally
prove finite-state realizability and finite-cover progress classification;
ExecutableHiding proves actual bounded evaluation equals classical hiding
under a verified cover. The historical proposals below remain useful for
understanding the original gaps, not as a current checklist.

**Finding:** the implementation is a coherent, formally checked directed
counterpart of the traversal-language verification theory. The strongest
bridge is an independent language-only composition formula proved
equivalent to operational execution for every finite public history.
It is not an unrestricted gizmo algebra and does not establish that
the original open question is solved in every intended interpretation.

## Source constraints

[Chung et al., Gadgets and Gizmos, arXiv:2612.10147v1](https://arxiv.org/html/2612.10147v1):
Defs. 3.3–3.9 use sequences of location-pair traversals, closed under
transitive contraction and insertion of self-loops; the derivative after
a history represents a behavior/state. Defs. 3.10–3.15 construct simulations
via interleaving local histories, quotienting equivalent locations and
restricting exposed ports. Prop. 3.13 characterizes the quotient via a
finite contraction witness. Props. 3.17–3.22 establish derivative, closure
and composition identities. Def. 3.26, Lemma 3.27 and Thm. 3.29 connect
regularity, finitely many residual languages and closure under finite
simulation. Def. 5.3 requires basis paths to connect public endpoints
without intermediate public locations; Thm. 5.4 characterizes the induced
traversal language using an NFA. These are prior mathematical results,
including the behavior-over-representation principle.

The [§6.2 I/O item](https://arxiv.org/html/2612.10147v1#S6.SS2)
asks about extending this style of semantics to deterministic I/O
gadgets. The earlier [Hendrickson thesis, §7.3, printed p.83
(2021)](https://erikdemaine.org/theses/dhendricksonM.pdf#page=83)
asks the same thing. This identifies a research direction in those
sources, not definitive evidence of an unsolved problem throughout
all subsequent literature.

[Ani et al., Trains, Games, and Complexity,
§1.2 and §1.5](https://arxiv.org/html/2005.03192v2) specify
more restrictive assumptions:

1. Every location is an inlet or outlet; transitions go from
   the former to the latter. Deterministic primitive gadgets
   are total: one traversal for every state and inlet.
2. A connected wire class has at most one inlet. Multiple outlets
   may merge into that inlet. A class with no inlet is a dead-end;
   this differs from a gadget whose local transition is missing.
3. Their zero-player simulation maps to distinct input and output
   locations and preserves successive input/output responses.

Our mathematical model admits partial transitions, and its public entry
map need not be injective. It is accordingly broader than Ani's literal
primitive class. The total, port-distinct special case is the natural
target for interpreting their published notion.

## Checked bridge

| Source idea | Exact directed counterpart |
| --- | --- |
| Def. 3.6 traversal language and Def. 3.8 derivative | IOLanguage.Language, behavior, residual_native: strict directed, nonempty prefix-closed successful history language, with next output functional after each legal history. |
| Def. 3.10 product | DirectedTensor.tensor_trace / tensor_language for binary independent factors; LanguageTensor.tensor for arbitrary site-indexed tagged internal visits and their local projected histories. |
| Defs. 3.11–3.15, restricted directed replacement of the unrestricted quotient | LanguageTensor.Routed follows a fixed output-to-inlet or exposed-exit wire; Expands factors each public event into exactly one directed block. Neither definition invokes the executor. |
| Prop. 3.13 contraction witnesses and Def. 5.3 endpoint condition | LanguageTensor.routed_run, run_routed: operational exits correspond to directed local-event sequences with correct retained-state traces; length counts actual completed component crossings. |
| Composition | LanguageTensor.hidden_trace_iff proves correspondence for all successful external histories and their full final retained stores. public_language_iff equates independent tensor-plus-directed-contraction with operational hidden language. |
| Representation-independent substitution | IOLanguage.equivalent_step/equivalent_blocked derive residual correspondence; context_run and DirectedWiring.hidden_equivalent prove congruence for arbitrary fixed branchless wiring. |
| Realized component substitution | Substitution.first_exit_lift, reflect_boundary, context_iff and DirectedGizmos.substitute_behavior transport actual certified local microstep paths with positive event cost, no premature checkpoint, frame preservation, and no fabricated undefined-port exit. |

### Principal theorem

For a circuit C, external entry map e, initial store s and finite
directed public history h, define each l_j as the behavior of the
j-th component initialized to s j. The tensor of l and xs says every
site's projection of tagged internal visits xs is in its local
language. Expands says xs concatenates one finite connected route
block per public input/output event, following actual directed wires.

Checked declaration PriorArt.LanguageTensor.public_language_iff:

    accepts (hidden C e) s h
      iff exists xs, Expands C.wire e h xs and tensor l xs

The right side depends only on local initialized languages and wiring,
not internal state representations or a global step routine.
The left side is operational hiding of the deterministic network.
This is stronger than two differently encoded executors agreeing
by assumption.

The stronger hidden_trace_iff retains the entire final site store.
Its forward direction decomposes each actual external crossing into
a finite directed route; its reverse direction composes local
projections to an actual executor path, splitting each site's retained
history at each public boundary. No self-loop or intermediary global
choice is introduced. This is a precise language-level analogue of
tensor and directed path contraction.

The construction is checked for arbitrary site types and finite
histories. It is not an algorithm for deciding unbounded reachability:
the residual-language realization and hidden transition definition can
use classical choice. Concrete executable proof obligations remain
separate. Arbitrary infinite site types are a mathematical result,
not finite realizability.

## What would still be needed for stronger identification

### 1. Is this literally Chung's quotient?

No. IOLanguage.not_unrestricted_selfloop proves raw strict I/O
language cannot satisfy unrestricted self-loop insertion on a
nonempty port type. This is not a defect of their model: such
self-loops permit an agent to remain at a location without a
required physical transition. Adjoining inert self-loops and
forgetting them may embed strict local languages into ordinary
gizmos, but our theorem uses a replacement composition operation
rather than their unrestricted location-identity quotient.

For example, place two deterministic constant-output gadgets with
inlets connected to the same output wire. The unrestricted connection
class permits both continuations, while a branchless machine
cannot choose both. Ani explicitly excludes it. Even with branchless
wiring, an unrestricted quotient can contract to a public inlet
reachable from an internal outlet, admitting traversals ending at
an inlet; the strict grammar exposes only public in→out completions.

**Next mapping theorem:** take the ordinary gizmo closure of strict
local events under inert self-loops and contractions, with
locations tagged by site and by input versus output. Restrict
connection classes to at most one inlet, and require exposed output
classes contain no internal inlet and all designated public
input/output classes be distinct. Prove that projection of the
ordinary product/quotient/subgizmo to strict public in→out events
equals publicLanguage. For the reverse direction use Prop. 3.13's
contraction witness: split each public event into a connected
primitive route, remove stutters, and use the unique inlet per class
to recover the directed grammar. This would establish an explicit
mapping to their actual operators, not just a similar new operator.

### 2. Totality, sinks and port injectivity

The directed partial class closes under hiding: the result is an
ordinary partial component. The total deterministic class need not
close: a one-port identity gadget whose outlet feeds back into its
inlet can loop forever without exposed exit despite totality of its
leaf. Ani's total public gadget class requires completion for each
admitted input and reachable ready state; hidden_iff then gives
totality there.

A terminal sink modeled as an E value is counted by hidden as an
external completion. If such sinks are capacity, dead-end or depletion
rather than genuine outputs, use a distinct fault summand and restrict
successful histories accordingly. A goal encountered before any
public exit is a different observation. Current proofs concern the
chosen boundaries; they do not decide which physical sinks qualify.
Likewise the entry map may identify two external inlets. To match
Ani impose injectivity or insert costed separate entry adapters. The
generic theorem intentionally allows more.

### 3. Regularity and normal-form algebra

IOLanguage.realize_language uses legal histories as states, not
a minimal finite residual quotient. Histories can be infinite in
number even when there are finitely many residual behaviors.
Chung Lemma 3.27 connects finite residuals to regularity; mechanizing
the finite-residual counterpart and computable finite representatives
would complete the finite-state parallel. It would specialize
familiar automata results, not itself constitute new mathematics.

hidden_equivalent permits repeated hierarchical substitution;
public_language_iff describes one composition level by route blocks.
Equality of hierarchical and directly flattened language compositions
requires explicit disjoint flattening maps and preservation of route
ownership. Executable network-flattening and exact leaf-level costs
are separate: Substitution counts dispatch and commit at each level.
Claiming exact equality of physical crossing counts through arbitrary
hierarchy without this proof is premature.

### 4. Completed histories, failure and time

The abstract language records only completed external traversals.
A blocked component and divergent component may have no completed
crossing for the same input. Absence of a successful route does not
tell which occurred. Local Contract requires a no-readout proof for
undefined ports, and example blocked/divergent machines have
provably different microstep traces. Observable.Refinement additionally
handles typed result observations under its stated progress and
stopping premises. These are strengthened proof layers, not
information which magically survives data abstraction. Time, energy,
collisions, capacity and source-program halting need explicit
additional observations or native proof obligations.

## Recommendation

A formal certified directed traversal-language analogue for
branchless single-token I/O networks is a credible contribution
toward the open direction in Chung et al. It now has an
executor-independent composition formula, positive finite first-exit
refinement, reflected boundary behavior, and cut/failure controls.
This is more specific than claiming generic simulation mathematics
or Lean universality are new.

For a robust claim of answering the stated direction, prioritize the
language projection theorem back into the actual quotient on the
disciplined subclass above. For cases outside that subclass show why
a directed modification is necessary. Establish finite residual
closure and hierarchy flattening, then instantiate actual
Bickford/Pitt/UMC/Ani cases. Keep direct UMC universality/resource
results and mechanical limitations separate. No claim to solve
arbitrary one-player gizmos, multiplayer, planarity, or collision
mechanics is warranted.

## Verification

LanguageTensor.lean compiled under Lean 4.24.0:

    lake env lean -DwarningAsError=true LanguageTensor.lean

Seven printed theorem dependency reports, only standard Lean axioms.
No custom axioms or proof placeholders. The module imports current
checked DirectedWiring and adds no project configuration.
