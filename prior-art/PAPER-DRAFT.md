# Directed Deterministic Gadgets: Language Semantics and Certified Composition

*Manuscript draft — ideal discrete models; all theorem statements below have
a corresponding checked declaration identified in the text.*

## Abstract

In a deterministic switching network, a token enters a local stateful
component, updates its retained state, and follows a uniquely prescribed
continuation. We give a directed traversal-language semantics for these
networks and an exact composition theorem: the public histories of a wired
network are precisely the contractions of finite directed route blocks
whose site-wise projections belong to the independently initialized
component languages. On branchless connection classes, we prove that
restricting the ordinary gizmo tensor and quotient to strict exposed
input-to-terminal histories recovers the same language. We establish
behavioral congruence for hiding and feedback.
For operational realizations we establish a complementary substitution
theorem, requiring a finite first exit for each defined crossing and absence
of any successful exit for an undefined crossing. This yields both forward
simulation and reflection of complete boundary configurations. Finite
residual realizations and finite-cover progress certificates complement
the success-language semantics. We apply
the framework to three marble-computation constructions: a native
reconstruction of Bickford's double-switch machine, Pitt's query/compute
protocol, and a shared-switch computer with fixed and table-specific
universal constructions. Their native refinement proofs establish typed
observation agreement and extensible finite memory without identifying
different resource units. A matched-source comparison distinguishes
native double-switch, switch/line and hopper-phase costs. The definitions,
main theorems and concrete certificates are mechanized in Lean. All
results concern ideal transition systems; mechanical realization is a
separate obligation.

**Keywords:** deterministic I/O gadgets; traversal languages; behavioral
equivalence; contextual substitution; Turing machines; mechanical
computation; formal verification.

## 1. Introduction

A branch in a marble run can carry information without carrying a marked
marble. If the marble follows the left rather than the right track, its
position represents the result of an earlier operation. If the tracks
subsequently merge, that distinction is lost unless some component has
retained it. An ordinary switching device can therefore be a memory,
a read operation and a device for controlling the next operation. A network
of such devices can implement a computation; its wiring specifies not
only which operation is possible but which operation will actually occur
next.

The deterministic version of this idea is not new. Bickford [1] described
marble computation with coupled branching switches; Pitt [2] proved
universality of a natural ideal extension of the commercial Turing Tumble
toy, including an arrangement of repeating tape cells. Ani et al. [3]
studied deterministic input/output gadgets in branchless networks, giving
universality results for the gadget simulation relation. In particular,
their Figure 3(e) already contains a primitive with a shared Boolean state,
a branching complement entrance and a blind complement entrance. We call
it a switch/line, or S/L, site below. We make no priority claim about this
primitive, single-marble computation, or the possibility of universal
computation in a marble machine. Figure 1 compares the ideal switching
bases and their literal local substitutions.
![Figure 1: Native vocabulary and literal basis translations](figures/01-native-bases.svg)

**Figure 1. Native vocabulary and literal basis translations.** (a) A S/L site, as in Ani et al.'s Figure 3(e), has two entrances sharing one retained Boolean. Both flip the state, but only S reports the old bit through its outlet. (b) Bickford's double switch exposes the old bit through either branching mouth. Merging the two B outlets realizes the S/L line without removing its state update. (c) Two S/L sites cross-wired from each site's line outlet to the other site's switch inlet realize the double switch when their bits agree at each boundary. The A-entry example displays the intermediate unequal pair. The output labels follow the actual `Basis.pairCircuit`; branch outputs from site B are public A outputs and vice versa. The exact correspondence, two-crossing visit bound and broken wire counterexample are proved by `Basis.double_to_sl`, `Basis.sl_to_double`, `Basis.pair_network_step` and `Basis.cut_pair`. Neither direction makes a claim of physical equivalence or minimality.



A different question concerns composition. Suppose a device is described
by its possible traversals between public ports. How can this description
be composed using only the histories of its constituent devices, rather
than using their internal representations? And when a traversal is
implemented by an assembly of smaller, explicitly executed components,
when is the assembly a valid replacement in every deterministic context?
An assembly whose advertised transition is correct when it completes is
not necessarily a faithful implementation: it might leave by an
unadvertised port, complete too early, or exhibit a successful return
for an input on which the specification is undefined.

The broader motion-planning framework of Demaine et al. [4] and Chung et
al. [5] provides a language of traversals and operations on connection
classes. The latter explicitly identifies deterministic input/output
gadgets as a direction for further development in §6.2, a direction
already articulated in Hendrickson’s 2021 MIT thesis [8, §7.3, p. 83].
A strict
input/output system differs from unrestricted agent navigation in an
important respect: a completed action determines one next input, or a
terminal label; it cannot select a new continuation merely because
several ports are identified. The unrestricted traversal-language
axioms also allow self-loop insertion, while an entry connected to a
state-changing device need not permit a stuttering visit. These are
differences of model, not defects in the agent-navigation theory.
Sequential feedback semantics and multistep refinement themselves
long precede this work [6, 7].

We develop the following restricted account.

1. **Language composition.** We characterize initialized deterministic
   I/O behavior by prefix-closed languages with functional next outputs
   (Theorem 1). A separate language-only composition, consisting of
   independent local history projections and directed contraction,
   agrees exactly with the public operational network semantics
   (Theorem 2). At-most-one-inlet connection classes induce precisely
   this kind of deterministic routing (Theorem 3). We further prove
   compatibility with the ordinary gizmo tensor and quotient, restricted
   to strict input-to-terminal histories (Theorem 3a).
2. **Certified implementations.** We prove that a local first-exit
   contract, including a no-exit obligation for undefined transitions,
   permits substitution under any fixed directed wiring. The result
   preserves and reflects complete boundary configurations, including
   in feedback contexts (Theorem 4). It applies to different retained
   state representations via behavioral equivalence.
3. **Computation and resource accounting.** We construct native
   observation and finite-memory refinements for three independent
   designs. We additionally compare two concrete compilations on the
   same source execution in the same switching basis. A direct S/L
   compilation reserves 20n+1 sites per binary tape cell for n states;
   literal translation of our reconstructed double-switch cell reserves
   24n S/L sites. This ordering reverses in the double-switch basis.
   Hence the primitive choice is relevant to the resource statement.

This paper investigates the directed specialization, not an unrestricted
algebra of all motion-planning gadgets. Its mechanization keeps
transition definitions, local certificates, source interpreters and
observational claims separate. In particular the ideal network
transition does not call the source evaluator. The executable
descriptions are instances of the theory, not merely illustrations.

## 2. Stateful directed components

### 2.1. Operational semantics

A component has a state set S, an input set I, an output set O, and a
partial function

    δ : S × I ⇀ O × S.

The two port types are distinct, even if represented by identical
underlying numbers. If δ(s,i) = (o,t), entry at i in state s causes the
token to leave at o and changes the state to t. Undefinedness means that
no completed crossing is provided by this component's specification.
It does not, by itself, distinguish a dead end from an infinite internal
execution. A concrete mechanism may require many microsteps to
implement δ.

Let J be a set of sites with decidable equality. For notation we take the
sites to use common ambient types S, I and O, with component δⱼ at site
j. A global store σ : J → S gives each site its own retained state.
A position is either an inlet (j,i) or an exposed terminal e ∈ E.
A fixed wire function

    w : J × O → (J × I) ⊔ E

determines the destination after one completed component crossing.
If δⱼ(σ(j),i) = (o,t), then

    ((j,i),σ) → (w(j,o),σ[j ↦ t]).

Otherwise there is no step. There is no step from an exposed terminal.
Different outlets may have the same destination; returning to the same
inlet is permitted. Only the visited site is modified. Exposed terminal
labels may identify successful outputs, capacity failures or other
terminal observations; interpretation of these labels is a separate
part of a model.

Write run(F,k,x) for k successive applications of a partial deterministic
step F, defined only if all k applications exist. By definition
run(F,0,x) = x. Concatenation of successful prefixes satisfies

    run(F,k+l,x) = run(F,l,run(F,k,x))

with the convention that undefinedness propagates. This is the
ordinary partial-step semantics underlying our proofs.

The network definition does not require finiteness of J. Its claims
about execution are about finite prefixes; when J is infinite, finite
physical realizability requires a separate extension argument.

*Mechanization:* Network.Component, Network.Circuit, Network.advance,
Network.cross_frame and Common.run_append.

### 2.2. Initialized directed histories

A completed traversal of a local component is an event (i,o) in I × O.
Let Lₛ ⊆ (I × O)* be the set of all finite histories realizable from
initial state s. Explicitly, a history of length k is accepted if there
are states s₀,…,sₖ, with s₀ = s, satisfying
δ(sᵣ,iᵣ) = (oᵣ,sᵣ₊₁) for each event (iᵣ,oᵣ).
Write traceδ(s,h,t) when the history h terminates at state t.

A directed history language L is initialized and functional if:

- the empty history ε belongs to L;
- if xy ∈ L then x ∈ L;
- for every history h and input i, if h(i,o) and h(i,o′) both belong
  to L, then o = o′.

The third condition applies after every successful history; it is not
only a condition on the first local transition.

**Theorem 1 (behavioral representation).** Every initialized partial
deterministic I/O component induces a functional directed history language.
Conversely every functional directed history language has an initialized
partial deterministic I/O realization with that language. If
traceδ(s,h,t), then its residual after h is Lₜ:

    (∀ k) hk ∈ Lₛ  ⇔  k ∈ Lₜ.

*Proof.* The empty history and prefixes follow from the trace definition.
The same input and output history determines its final state uniquely,
by induction on length and the fact that δ is a function. At that state,
another fixed input cannot give two different outputs. For the converse
take legal histories as the states, ε as the initial state, and send
(h,i) to (o,h(i,o)) exactly when h(i,o) ∈ L. The output is unique by
functionality. Induction on the executed sequence proves both directions
of language equality. Splitting a native trace at h, using uniqueness
of its intermediate state, proves the residual identity. □

The converse is a mathematical representation, not an implementation
algorithm. Its state set may be infinite and selection of an existing
output may not be computable. Finite native component tables, not
this abstract existence construction, are used for executable
certificates below.

*Mechanization:* IOLanguage.next_functional, IOLanguage.realize_language,
IOLanguage.trace_unique, IOLanguage.residual_native.

### 2.3. Finite realization and its effective boundary

The residual construction above also supplies a finite-state
characterization. For a legal history h, write h⁻¹L = {x : hx ∈ L}.
Only residuals following legal histories are considered; a rejected
history is not an initialized reachable state.

**Proposition 1.** A functional directed history language admits a
realization with at most n retained states if and only if its set
of distinct reachable residuals admits an injection into Fin n.

For necessity, every reachable residual in a realization is the
language of one of its reachable retained states, by Theorem 1.
For sufficiency, take extensional residuals as states: an accepted
event selects its unique output and the derivative residual.
An injection into Fin n transports this partial transition to
numbered states; unreachable padding is harmless. Induction on
histories establishes equivalence of the realized language.
The finite characterization is the familiar residual-language
idea specialized to strict I/O events, not a new Myhill–Nerode
theorem for arbitrary languages.

Neither counting residuals of an arbitrary predicate nor discovering
a finite enumeration of them is claimed algorithmic. For execution,
we instead accept a finite table of numbered state transitions
alongside residual certificates: the initial label must name the
initial residual; each defined entry has a legal output and the
derivative residual as successor; an undefined entry excludes every
one-event output. The executable transition is simply the supplied
lookup function. A direct induction proves exact language
realization by every such certified table. Thus logical existence
of a residual realization and executable verification of a supplied
finite realization are distinct claims.

*Mechanization:* FiniteResidual.finite_residual_iff,
FiniteResidual.CertifiedTable, tableMachine, table_realizes.

## 3. A language-only composition theorem

### 3.1. Independent histories and directed contraction

The initialized languages of independent sites can be combined without
mentioning their local states. A tagged visit is (j,i,o), where j names
the visited site. For a sequence x of tagged visits, let πⱼ(x) delete
events belonging to other sites and remove the remaining site tags.
Define

    Tensor(L,x)  ⇔  ∀ j, πⱼ(x) ∈ Lⱼ.

This permits arbitrary interleavings of independent site histories before
imposing any wiring condition. In a wired single-token system, not all
of these interleavings describe an actual route.

Fix an external input map η : P → J × I. A route block from input p
to terminal e is a finite tagged sequence x = v₁…vₖ satisfying these
conditions:

1. Its first inlet is η(p).
2. If vᵣ = (j,i,o) is not last, w(j,o) is the next visit's inlet.
3. The last output is wired to e ∈ E.

A block cannot contain an intermediate exposed terminal: no further
component transition begins at such a terminal. Each external event
(p,e) expands into one block. A finite public history h thus expands
to the concatenation of its blocks, denoted Expands(w,η,h,x). The
language-only contraction is

    Public(w,η,L,h) ⇔ ∃ x, Expands(w,η,h,x) ∧ Tensor(L,x).       (1)

The right side uses only local initialized languages, names and fixed
wires. It neither calls a global evaluator nor chooses an output by
searching the source machine.

For comparison define an operational hidden component H with initial
store σ. Its crossing from p to e and final store τ exists exactly when
some finite application of the native network step from (η(p),σ)
reaches (e,τ). A reached exposed terminal cannot take a further
step. Determinism therefore fixes both its result and length.
Define

    Stores(C,σ,τ,x) ⇔ ∀ j, traceδⱼ(σ(j),πⱼ(x),τ(j)).

**Theorem 2 (directed composition).** Let C be the operational circuit,
and Lⱼ the initialized language of component j from σ(j). For every
finite public history h and store τ,

    traceH(σ,h,τ)
      ⇔ ∃ x, Expands(w,η,h,x) ∧ Stores(C,σ,τ,x).               (2)

Consequently

    h ∈ L_H,σ  ⇔  Public(w,η,L,h).                             (3)

The witnessed length of a route block is exactly the number of
completed component steps at the level of C.

*Proof.* The basic lemma is the one-event frame property. A list of
tagged local traces beginning with (j,i,o) can have that event removed
if and only if site j takes δⱼ(σ(j),i) = (o,t), and the remaining
projected histories use the store σ[j ↦ t]. Every other projected
history is unchanged. Thus a route block with its prescribed local
traces executes, by induction on the block length, the corresponding
native path step for step. Conversely a successful native path gives
these tagged visits by recording each actual inlet and output.
Splitting each local trace at a segment boundary reconstructs the
intermediate store for the whole network. Applying these block
arguments successively gives (2). Taking existence of the terminal
store gives (3), since each site's local history has a unique resulting
state when accepted. The formal development allows arbitrary site
types and uses classical choice when assembling their local
existential final-state witnesses. □

The result concerns complete external histories, rather than arbitrary
interleavings or the enumeration of possible internal prefixes. This
is the useful distinction when a circuit is used as a component of
another circuit. An output can be connected to a previous input;
equations (2)–(3) do not impose a topological ordering or prohibit
feedback.

*Mechanization:* LanguageTensor.stores_cons, routed_run, run_routed,
hidden_trace_iff, public_language_iff; DirectedWiring.completion_unique.
The binary independent tensor counterpart is DirectedTensor.tensor_trace
and tensor_language.

### 3.2. Branchless routing classes and their limitation

Instead of directly supplying w, suppose we start with an equivalence
relation on tagged input/output locations. Each class has at most
one inlet. If a class has that inlet, entering the class continues
there; if it has none, it receives a terminal label. The class does
not become a success merely because it is terminal.

**Theorem 3 (connection-class correspondence).** Every such
at-most-one-inlet class system, with terminal classes distinguished,
induces deterministic directed wiring. Conversely every fixed wire
function as above induces a canonical class system satisfying the
at-most-one-inlet condition. Directed class-route expansions and
static-wire expansions coincide, and hence give the same public
language and operational execution.

*Proof.* Class membership of an inlet is equivalent to that class's
destination being precisely that inlet. Uniqueness follows from the
hypothesis, and existence defines the routing function at every
inlet-containing class. Inlet-free classes are terminal. Induction
on a directed block then replaces the condition of belonging to the
same class by taking the unique static wire, in either direction.
For the converse assign each inlet its own destination class and
each outlet its actual wire destination class. This construction
recovers the wire function unchanged. □

This identifies the routing restriction in Ani et al. [3, §1.2].
Their primitive deterministic I/O gadgets are total and the simulation
uses distinct public ports. Our model permits partial crossings and
possibly aliased public entry maps, so literal instances of their
special case must impose totality and entry injectivity as appropriate.
Total primitive components need not give a total hidden component:
a single total component wired back to its own inlet can run forever
without a public exit.

Chung et al. [5, Defs. 3.6–3.15] use traversal languages closed under
self-loop insertion and transitive contraction, with an unrestricted
location quotient. In their model an agent can stay at a location or
choose among connections. A strict input/output event is a pair
whose first coordinate is tagged as input and second as output.
The event (p,p) cannot occur in that grammar for any one tagged
location p. Consequently the raw strict language cannot satisfy
their self-loop insertion axiom when a port exists. Likewise a
connection class holding two distinct inlets does not admit the
deterministic continuation relation of Theorem 3.

These examples show precisely why we use a restricted directed
composition operation. Theorems 2 and 3 are an analogue of a
language product and quotient for this narrower grammar, not a
proof that the unrestricted operation can be used unchanged.
We now establish an embedding/projection theorem for this exact
branchless restriction. It does not equate the unrestricted whole
quotient language with a strict directed language.

*Mechanization:* DirectedQuotient.fromEquivalence,
quotient_connections_exact, class_route_iff, class_public_iff,
class_execution_iff, wire_roundtrip, bad_not_branchless;
IOLanguage.not_unrestricted_selfloop.

### 3.3. Compatibility with the ordinary gizmo quotient

The negative self-loop example does not prevent an embedding into
ordinary gizmo languages. Figure 2 illustrates why actual visit identity
must survive class projection.
![Figure 2: Directed composition with tagged visits](figures/02-directed-contraction.svg)

**Figure 2. Directed composition with tagged visits.** An illustrative two-S/L-site network using the exact `Basis.slVisit` rules. From initial store (A,B)=(0,0), the legal local A history consists of the switch visits with outputs S₀ then S₁; B's line visit flips its bit. Class X identifies A.S and A.S₀, class Y identifies A.S₁ and B.L, and class Z exposes B.L′. The unused A line ports and unused B switch ports are not drawn; they can each belong to singleton classes. These classes satisfy the at-most-one-inlet rule. The shuffle [A₁,A₂,B₁] is legal site-wise and forms a directed X→X→Y→Z route. Adjacent contraction yields the public history [(X,Z)], but the retained endpoints are (0,1), not (0,0). The genuine A₁ feedback visit and an inserted inert original-port stutter both project to (X,X); only the latter may be erased. This example illustrates `LanguageTensor`, `DirectedQuotient` and the checked `ChungCompatibility.contraction_blocks`, `ChungCompatibility.contracted_iff`, `ChungCompatibility.projected_execution_iff` theorems. It is a schematic instantiation of their definitions, not a separately formalized or collision-simulated hardware example.

 Start from distinct original input and
output tags. For each local language L, adjoin inert events (p,p)
at original port p without changing its legal sequence of genuine
input/output visits. Formally the embedded ordinary language is
the set of arc histories obtained from an original tagged history
of visits and stutters whose visit erasure belongs to L.

The embedded language is prefix closed and closed both under
inserting a self-loop and under contracting adjacent composable
arcs. Before quotienting, two genuine visits cannot be composable
adjacent arcs: an output tag cannot equal an input tag. Hence a
local contraction changes at most the placement of an inert
stutter, not the sequence of genuine visits. This proves the
ordinary gizmo axioms of [5, Def. 3.6] for the embedding.

Now take the ordinary tensor as in [5, Def. 3.10]: each arc is
in one original site, and that site's projected sequence belongs
to its embedded ordinary language. Map the two endpoints of each
event to their equivalence classes and close under adjacent
transitive contraction (the quotient of [5, Defs. 3.11–3.12]).
The contraction witnesses are consecutive nonempty composable
blocks of original events, as in the authors' characterization
of quotient membership (Prop. 3.13). Keep track of the origin
of each event until its contraction is justified. In particular
a genuine visit may map to a same-class arc because a feedback
wire identifies its endpoints; it is not an inserted inert
self-loop and must not be erased.

**Theorem 3a (strict projection of the ordinary quotient).**
Let the equivalence classes of original tagged ports have at
most one inlet each. Let the external input map name original
inlets, and let exposed terminal locations be precisely
inlet-free classes. For an initialized directed component
network at store σ and any finite public history h expressed
as a sequence of exposed input-to-terminal events, map h to
the pairs of corresponding quotient classes. This mapped
history belongs to the ordinary quotient of the tensor of
embedded local languages if and only if h belongs to the
operational hidden directed language.

*Proof.* First embed the local languages as above. Before
quotienting, the origin tag of either an actual visit or inert
stutter is recoverable from its original typed endpoints.
The ordinary tensor is therefore equivalent to the tagged
interleaving witness with every erased local projection legal.
After mapping to the quotient classes, induction on adjacent
contractions proves that a contracted history partitions its
original events into consecutive composable blocks with the
advertised endpoints. Within each block erase only original
inert stutters. The block begins at the unique inlet of its
first class. Every actual visit to the next class must continue
through its unique inlet, if it has one. The final class has no
inlet, so the resulting sequence is exactly a directed route
block to that terminal. An input-to-terminal block cannot be
empty after erasure, since inlet and terminal classes are
disjoint. Conversely a directed route block expands into its
actual original visits, all composable in the class space;
successive adjacent contractions produce its exposed endpoints.
The tensor legality and Theorem 2 then yield the desired
equivalence. □

This is an affirmative compatibility statement for strict
completed I/O histories in the branchless setting of the
direction raised by [8, §7.3] and [5, §6.2]. The authors already
establish the general contraction principle and basis description in
[5, Prop. 3.13 and §5.1]. Our contribution is the typed, uniquely routed
specialization and the exact strict-projection correspondence, not the
origin of the contraction or basis principle. It is not equality of their
entire unrestricted quotient language with the directed I/O
language; additional unrestricted histories, including
inlet-to-inlet events, may still occur. A directed block may
also revisit an exposed input class internally, so the theorem
does not impose the no-intermediate-public-location condition
used for their basis paths in Def. 5.3. It compares successful
external traversals, not execution times, blockage versus
divergence, or physical parts. An explicit separation sharpens this limitation: two finite directed
circuits with total local transitions have identical hidden crossing
functions from every state, hence identical strict completed histories,
yet their ordinary quotient languages differ. Both loop indefinitely
from an exposed inlet: the first sets a retained bit to 1, the second
preserves the bit. A second inlet reads it and exits. From initial bit 0,
the ordinary quotient permits the first circuit’s genuine inlet-to-inlet
visit followed by a read yielding 1, which the second circuit cannot
match. Since both crossings diverge, even distinguishing blockage from
divergence cannot repair this loss of behavior. This is a counterexample to extending
the strict correspondence to the unrestricted ordinary languages.
If distinct public locations
are required, take an injective entry map; terminal labels are
already distinguished by their inlet-free class.

*Mechanization:* ChungCompatibility.embedded_is_gizmo, embedded_prefix,
ordinary_tensor_iff, ordinary_quotient_tagged, quotient_projection,
public_locations_distinct, contraction_blocks; ChungSeparation.total_separation.

## 4. Certified composition

### 4.1. Local behavior as a congruence

Call two initialized components behaviorally equivalent when they
admit exactly the same completed I/O histories. This permits
different local state representations. Theorem 1 implies that
following a legal event in behaviorally equivalent components
produces behaviorally equivalent residuals. They also agree on
which next inputs admit a completed crossing. This means definedness
of the abstract completed response, not eventual physical termination.

This fact lifts site-wise to a fixed directed network. Induct on
its number of steps: the current token position and each site's
residual language correspond. At the visited site, both
components either fail to offer a crossing or select the same
output and update to equivalent residuals. The static wire
therefore names the same next position in either representation.
The other sites are untouched. The argument and Theorem 2 establish
equivalence of externally hidden components in either context.

This congruence is an external success-language law. Replacing a
blocked local component with one that runs forever cannot create a
completed crossing, but it can change internal behavior. Behavioral
equivalence at this interface is not timing or liveness
equivalence for every imaginable observation.

*Mechanization:* IOLanguage.equivalent_step, equivalent_blocked,
context_step, context_run; DirectedWiring.hidden_equivalent.

### 4.2. Substitution of native implementations

A local realization of a component δ has a microstate set X,
initializer enter(i,s), native partial step g on X, and partial
readout R : X ⇀ O × S. The specification is used to establish
these independent obligations, not to define the native step:

- Initially, R(enter(i,s)) is undefined.
- If δ(s,i) = (o,t), there is k with 0 < k ≤ B and native state
  x satisfying run(g,k,enter(i,s)) = x and R(x) = (o,t).
  For every positive j < k the corresponding native prefix exists
  and its readout is undefined.
- If δ(s,i) is undefined, every reachable native state has undefined
  readout, for every finite native prefix.

The second condition is a first-exit contract: existence of a later
correct response is not enough. The third is a negative condition;
without it a claimed implementation of a partial port might
manufacture an unadvertised exit.

The surrounding context has public boundary states (position,store)
and active local states. A boundary step dispatches into the indicated
local realization; while active the site runs its native step until
it has a readout. A commit writes the returned retained value and
follows the wire specified by the returned output. Dispatch and commit
are explicit semantic events. The active machine is not given any
other site's retained state, and the specification table is not an
argument to this executor.

**Theorem 4 (certified substitution).** Given a local realization
satisfying the above contract for every site's specification with
bound B, any completed sequence of n specified network steps has
a native contextual execution ending at exactly the same boundary
configuration, of length at most (B+2)n. Conversely, every finite
contextual execution from a boundary to a boundary is a finite
specified network execution to that configuration. One local
first exit requiring k native steps gives a contextual first exit
of exactly k+2 events; every other site's state is preserved.

*Proof.* Dispatch activates a realization at its genuine initial
microstate. Its entire certified first-exit trace can be lifted
without seeing a readout sooner; commit then changes the sole
visited site and follows the fixed wire. This proves the local
claim and the forward statement by concatenation.

For reflection, induct on the length of the putative contextual
boundary trace. At a boundary, if the specification crossing is
undefined, the negative obligation prohibits every subsequent
positive boundary event; hence this case cannot occur. Otherwise
the certified local first exit exists. Determinism and the
absence of a premature readout imply that any reached boundary
past the initial one must lie at or after that first exit.
Factor the execution there and apply induction to the strictly
shorter remainder. At an exposed terminal there is no successor.
This proves reflection, not just preservation. □

The bound counts native steps in a hierarchical executor plus one
dispatch and one commit per completed crossing. It does not
silently identify these events with flat physical switch
contacts. Combining this theorem with the behavior congruence
above shows that replacing locally verified representations with
the same residual I/O behavior preserves reachable complete
boundary positions in arbitrary fixed contexts, even when the
retained state encodings differ.

*Mechanization:* Substitution.Contract, first_exit_lift, crossing,
finite_context, undefined_no_boundary, reflect_boundary, context_iff;
DirectedGizmos.substitute_behavior, positions_iff.

### 4.3. A replacement and its failure controls

A double switch has two independently addressable branching
entrances A and B sharing one retained Boolean bit. Either entrance
branches according to the old bit and complements that bit.
An S/L site has one such switch entrance and one blind complement
line with a fixed output.

Place two S/L sites A and B with initially agreeing bits. Wire
the line output of A to the switch entrance of B, and the line
output of B to the switch entrance of A. The external A entrance
uses A's line, then B's switch; the external B entrance uses B's
line, then A's switch. In either case the latter reads the shared
old value and both sites are complemented. The chosen outward
branch identifies the caller and its old bit; no separate source
state is needed to restore their agreement. This is a two-step
first-exit realization of the double switch. Conversely merging
the two branch outputs at one mouth of a double switch realizes
an S/L site with one double-switch traversal.

The checked feedback example sends the old-false output back to
the same external input and the old-true output to an exposed
terminal. The two successive double-switch crossings use four S/L
crossings and four dispatch/commit events; they restore the
initial bit. There is no earlier external terminal. Cutting the
internal line connection prevents completion. Two additional
test components, one blocking and the other running forever,
both have an undefined public crossing yet different native
traces. These examples test the scope of Theorem 4, rather than
treating absence of output as an equality of internal behavior.

*Mechanization:* Basis.double_to_sl, sl_to_double;
Substitution.Example.pair_contract, feedback_exit,
feedback_no_early_exit, cut_blocks, blocked_dead_end,
divergent_active. The finite checker authenticates concrete
state/port tables and fixed wire paths; its soundness is
Certificate.check_sound, and bounded completeness is
Certificate.check_complete.

### 4.4. Distinguishing noncompletion in finite execution

The success language alone does not determine whether a missing
response results from blockage or infinite internal execution.
We add an explicit native progress relation, not a new meaning
of successful history.

Starting at an internal configuration x, three mutually exclusive
possibilities exhaust deterministic partial execution:

1. a positive finite first exit occurs;
2. a finite prefix reaches an internal state with no successor,
   with no earlier ready state;
3. every finite prefix exists and remains internal.

The classical trichotomy follows by first considering existence of
a ready prefix and then existence of a stuck reachable state.
Determinism prevents two alternatives simultaneously. This result
does not require a finite state space and it is not a decision
algorithm in the unbounded case.

Suppose additionally that the entire reachable native configuration
set has a verified finite covering list of size N, with decidable
configuration equality and an executable ready test. Scan at most
N transitions, prioritizing the ready test before checking for a
missing successor. If an exit or blockage occurs it certifies the
corresponding finite prefix. Otherwise there are N+1 internal
configurations in the cover, so two are equal. In the deterministic
executor this exact repeat implies an indefinitely repeated positive
period remaining internal. A checker taking just the two repetition
indices replays the actual step function and verifies this lasso.
It is sound for any supplied lasso and complete for internal
divergence under the finite-cover premise. The proof is a standard
finite-state repetition argument, made explicit to prevent a timeout,
a repeated port with different retained memory, or an overflow
from being reported as computational halt or divergence.

*Mechanization:* Progress.classify, completes_not_blocked,
completes_not_diverges, blocked_not_diverges; Progress.scan_classifies,
checkLoop_sound, checkLoop_complete. The cover concerns *whole
configurations* and must itself be proved; the number of component
types is not such a bound.

This classifier makes the hidden component of §3 executable when
its reachable configurations have a finite cover: the public lookup
follows native steps for that cover length, accepting only an exposed
exit, without classical search over possible terminating traces.
ExecutableHiding.finite_cross_iff proves equality with the exact
operational completion relation for each covered initialization;
finite_hidden_eq proves equality of the executable and classical
public components uniformly given a cover of all configurations.
Given an explicit injection of complete stores into Fin n,
public_residual_bound also bounds the number of initialized public
residual languages by n. The transient position is not retained
public memory. These are effective realization and finite-state
results with explicit premises, not an algorithm for unbounded
halting or synthesizing a residual enumeration from an arbitrary
behavior predicate.

## 5. Native marble computations and their observations

We use the foregoing proof obligations to compare native ideal
models, not to force all mechanisms into a single elementary
crossing count. In a native source simulation an observed ready
checkpoint is related to a source configuration; that relation
need not identify their retained representations.

For related source and target states, assume each enabled source
step has a positive bounded target first exit to a related ready
state, that a stopped source has no target successor, and that
source and target observation functions agree at related states.
Also require every actual target observation to occur at a ready
state. Then induction on successful source steps gives forward
simulation, and factorization at successive first exits gives
reflection of every reached target checkpoint. In particular,
existence of a reached source observation equals existence of the
same reached target observation. The formal theorem
Observable.observation_iff states these hypotheses independently
of the primitive or source instruction vocabulary.

The three cases below discharge these obligations in different
ways (Figure 3).
![Figure 3: One abstract checkpoint step, different native carriers](figures/03-checkpoint-carriers.svg)

**Figure 3. One abstract checkpoint step, different native carriers.** The upper diagram depicts `Common.FirstExit` and `Observable.Refinement`: a source step is witnessed by a positive finite native path, related ready endpoints, and no premature ready checkpoint. The lower diagrams summarize the different native control return mechanisms, not the exact geometry or complete primitive paths: Bickford's ideal single token follows static wires, Pitt's protocol requests a query release and then a selected computation release, and UMC's direct compiler uses caller markers and shared data switches. The corresponding checked instances are `BickfordObservable.refinement`, `PittObservable.refinement`, `UMCObservable.UniversalLine.refinement`, and `DirectObservable.refinement`. The Direct-specific schematic also illustrates the distinct control carrier shared by both UMC constructions; it is not an exact seven-state line circuit. Transport or gravity supply assumptions are not mathematical refinements of one another. A phase, a primitive switch visit, a marble release and a physical energy expenditure are different quantities.

 They are not three physical realizations of one primitive.
Moreover, we have not replaced every native step in the complete
Pitt model by instances of the lower-level S/L site.

### 5.1. A reconstructed double-switch tape cell

Bickford's 2014 account [1] describes a cyclic shared switch,
a caller-recovery mechanism and a bounded Turing-machine simulation.
The complete original netlist and slide proof were not recovered.
We therefore build an independent completion in his native
double-switch vocabulary and distinguish its claims from his
published description.

For a binary machine with n states, make each tape-cell ring
contain 3n stations. A station has four double switches: a
visit marker, bit copy, phase marker and read helper. In a ready
state the auxiliary marks are clear and all copies of the tape
bit agree. There are n state-indexed read mouths and 2n distinct
restoration mouths, one for each state and old bit. A ring pass
visits every station, complements its stored bit and records the
visit. A second pass clears the marks; its return to the original
station is distinguished by the marker state. The final helper
reports the new bit. The station ordering is cyclic and ready
relations allow different cursor representations of the same
ring.

A read via the mouth named by q determines an actual output
branch labeled by the new bit. If that bit is the desired symbol,
the output wire goes directly to the next state/cell. If the
desired symbol was the old bit, the wire invokes the corresponding
restoration mouth and only then leaves the cell. Both possible
restoration outputs lead to the specified destination. Thus one
or two ring transactions realize a source instruction, with
caller identity represented by the selected route and auxiliary
mark, not by a hidden numerical state variable.
For 3n stations, one complete ring transaction costs 9n+8
double-switch crossings;
the ready station and agreement properties are proved rather than
assumed. The cell uses 12n double-switch sites.

The reconstructed finite tape has a distinct capacity terminal.
Its native observer reports the actual halted head and all decoded
ring bits, but not the preceding state number from a common halt
rail. We do not infer that number from the source. The finite
and extension proofs use this native observation.

*Mechanization:* Bickford.nSwitch and callerSearch;
BickfordRefinement.oneVisit, compile_related and site_count;
BickfordObservable.refinement; BickfordMemoryFamily.family and
literal_extension. These are new reconstructed artifacts, not
a claim of historical recovery.

### 5.2. Turing Tumble's query/compute cycle

Pitt's three-hopper construction [2, §§2.2, 4–5] has genuinely
different state and transport. A geared row has one retained bit
with multiple geared access sites. A read branches by the old
value and a second encounter restores it. A write to a desired
value has a second encounter exactly when the first would leave
the wrong bit. Merging the read exits gives a state-preserving
pass through the row.

The finite control uses one-hot state indicators Q, and each of
the repeated tape cells has head marker h, symbol S and access p
geared to the previous cell's h. Each source transition uses a
query ball followed by a computing ball. The query searches for
the unique active h, reads S without changing it and selects the 0
or 1 hopper. The computing ball follows the corresponding finite
control tree, writes the rows in reverse order, enters one of
four direction/write-bit lines, finds h, clears it, writes S and
sets the neighboring h via the p alias or the next cell.
A trigger initiates another query.

The native refinement explicitly models Q release, query interception,
compute release, compute interception, and next-query return as
five successive protocol phases. Each successful source transition
consumes two marbles from an abstract supply. Detecting a halt
requires the extra query/compute pair and four phases, stopping
at the finite-control interceptor rather than returning. The
halt route supplies the old Q label; h is decoded by scanning
the actual markers and S by reading the retained symbols. The
observer never uses the source configuration. On a failed boundary
move, prior Q and S writes are retained, but a new active h is
not established.

This reconstruction checks the actual destructive state scan,
reverse writes, and Write-0 action bus as native gear-row operations.
It does not flatten the complete apparatus into individual
ramps, gears and connectors. Pitt's §6 single-hopper polling and
query ladder are different from the three-hopper proof: the local
ladder transfer is checked separately, but the integrated polling
counter, timing and trigger realization are not claimed verified.
Supply credits count actual hopper releases, not measured energy.

*Mechanization:* Pitt.read_contract, write_contract, destructive_rewrite_contract,
compiled_pair_correct; PittRefinement.actionBus_head, bus_refines_native,
pair_first_exit, halt_first_exit, fault_effects, finite_reservoir_replay;
PittObservable.refinement, observation_iff; PittMemoryFamily.family,
literal_phase_extension.

### 5.3. The shared-switch computer

Our third native proof uses the S/L primitive already present in
Ani et al. [3, Fig. 3(e)]. Its direct compiler organizes one data
switch and two ten-site caller-marker flags per source state at
each integer tape address. The flags distinguish the source
entry and restoration continuation as the token crosses a
shared data switch. It can recover the caller after the routes
merge, since the mark was retained before the shared read. An
ordinary read has already complemented the bit; if this is its
desired new value, that is the write. Otherwise another visit
restores it. Clearing the relevant marks makes the cell reusable
at the next completed source inlet.

For every n-state binary transition table this supplies a
numbered footprint of 20n+1 switch sites per square: exactly one
data site and 2n blocks of ten flag sites. Every primitive inlet
reached from a source inlet belongs to this footprint; the proof
also excludes accesses to dormant padding. For zero-based state
q the exact local switch-visit count is 25+20q when the symbol
changes, and 60+40q when unchanged, including a halt. Source
instructions with a next state move by one square; a terminal
read preserves the scanned symbol. The ideal direct theorem
reflects halt and the full tape, head, and source state.

A separate fixed stored-program interpreter is not the direct
compiler. It uses a uniform line of four-symbol cells, each
with 1,666 S/L sites, and the fixed initial port 13 of cell zero.
The program inscription is on the negative side; data begins
at zero. A finite input determines the initialized graph state
without precomputing the source run. The chain of proofs through
the tag encoding and seven-state machine establishes exact
halt/output equivalence and nontermination in the fixed graph.
Its result representation encodes the tape relative to the
final head (including state and scanned bit), not arbitrary
absolute translation. The finite theorem preserves the same
decoded output on successful intervals of adequate extent.

The first-exit adapters treat the original raw steps as
authoritative. They add only observation/ready annotations which
erase to exactly the native run. In particular the direct
compiler is related to the common observation theorem and
reflection proved back into its original raw graph; it is not
a new interpreter in the target used to simulate the source.

*Mechanization:* Direct.footprint, siteAt_inj, siteAt_valid;
Direct.instruction_exact, Direct.universal, divergence;
Seven.universal, finite_universal; DirectObservable.refinement,
native_observation and original_universality;
UMCObservable.UniversalLine.refinement, arbitrary_program,
FiniteLine.exact_observation; RadiusFamily.family and literal_extension.
The Direct and Seven declarations are from the original universality
development, imported with pinned sources.

### 5.4. Memory and output agreements

A finite capacity result has a different quantifier from
universality on an infinite ideal tape. For a source with finite
input support, let need(a) give a finite extent containing
its current head and supported symbols. A family of target
machines at extent r has an initializer depending only on r
and the input, plus a locally proved simulation for consecutive
source configurations that both fit in r. For any finite source
run of n steps, take a maximum of need over its n+1 configurations.
For every extent larger than that maximum, all local first-exit
proofs apply successively to the initialized machine. This
establishes existence of a sufficient finite build for each
finite execution, not prediction of the required bound before
an arbitrary nonterminating run.

The stronger extension property is checked separately:
embedding an already initialized smaller board into a larger
one commutes with the native step when its successor survives
the old capacity. Induction on that old native path proves
literal trace preservation, rather than merely existential
re-simulation. The verified Bickford and fixed-line UMC
instances preserve their native switch/wire traces (the latter
with its boundary annotation); Pitt's proof preserves its native
protocol phases and retained-state changes. These are different
granularities. Capacity failures excluded by the survival
condition may become legal continuations in the larger machine.

Finally the Bickford and Pitt source conventions are related on
an ordinary shared finite binary tape by extending symbols
beyond the finite extent with zero. For any finite interior run
and final unchanged-bit halt rule, CompareHalts.both_halt
constructs independent native terminal executions. Their actual
observers agree on the final head and tape contents. Pitt's
route additionally retains the source-state label, whereas
the reconstructed Bickford halt rail does not. The comparison
therefore uses the common projection, not an artificially
strengthened output decoder.

*Mechanization:* MemoryFamily.every_finite_prefix, literal_extension;
CompareSources.prefix_native, two_carriers_same_prefix;
CompareHalts.both_halt. Per-native memory instances are as identified
above.

## 6. A matched-source resource comparison

The previous results make precise which resource units can be compared.
Consider the three-state binary source below, with an initial head at 1
and tape 010 at cells 0,1,2 (all other symbols zero). The four ordinary
instructions are:

| State | Scan | Write | Move | Next |
|---:|---:|---:|:---:|---:|
| 0 | 1 | 1 | R | 0 |
| 0 | 0 | 0 | L | 1 |
| 1 | 1 | 0 | L | 1 |
| 1 | 0 | 0 | R | 2 |

State 2 halts without changing the current symbol. Starting in state 0,
the head sequence is 1,2,1,0,1, and the final tape is 000 with head 1.
This is a finite run of the unary-erasure machine used in Pitt [2,
§4]. The halt is detected after the four ordinary source moves.

A direct comparison of native numbers would be invalid because the
double-switch and S/L sites have different public ports. The substitutions
in §4.3 yield a literal, not optimized, common-basis comparison. The
independent Bickford-basis ring has 3n stations with four double-switch
sites each; a literal two-S/L replacement has 24n sites per cell.
The direct S/L compiler has 20n+1 sites per cell. Therefore for n > 0,

    20n+1 < 24n.

Under the reverse, literal merged-output translation to double-switch
sites, the Bickford-basis cell has 12n sites and the UMC Direct cell has
20n+1 sites; the ordering is reversed. Both constructions have linear
site-count bounds. Neither establishes a minimum or an asymptotic
separation for the primitive classes.

The exact local costs also admit a parametric comparison. For a
source state q indexed from zero among n states, a changed write costs
18n+16 literal S/L crossings in the Bickford reconstruction and
25+20q in the direct compiler; an unchanged write or halt costs
36n+32 and 60+40q, respectively. The direct compiler is strictly
cheaper exactly when 20q+9 < 18n (changed) or 10q+7 < 9n
(unchanged). For every n ≥ 6 there are changed-write states favoring
opposite directions, and for every n ≥ 4 the same holds for unchanged
writes. These inequalities and witness instructions follow from the
actual native cost lemmas. If C,U count changed and unchanged writes
and R_C,R_U sum their state indices along a finite instruction path,
the aggregate S/L costs are (18n+16)C+(36n+32)U and
25C+60U+20R_C+40R_U. Thus the direct compiler has a smaller
literal per-cell footprint but no uniform crossing-cost dominance.

The exact same-source measurements are:

| Quantity | Bickford native reconstruction | Literal S/L expansion of Bickford | Direct S/L | Pitt native |
|---|---:|---:|---:|---:|
| Stateful sites per cell | 36 double | 72 S/L | 61 S/L | not audited in same basis |
| Sites across three used cells | 108 double | 216 S/L | 183 S/L | — |
| Switch crossings, including halt | 315 double | 630 S/L | 405 S/L | unknown in same basis |
| Additional semantic wire/route events | 19 | excluded from crossing count | wire included in native primitive step | different unit |
| Native protocol phases | — | — | — | 24 |
| Marbles supplied | one circulating token | same | one circulating token | 10 releases |

The Bickford native count is obtained by annotating the original
executor with an observational event classifier whose annotation erases
back to that executor. The literal expansion is also generated as a
flat 216-site static graph with doubled states and translated wires;
its complete 630-crossing trace, halt rail and final paired retained
bits are checked by the finite kernel certificate. Cutting one internal
line in the expanded cell makes the certificate fail. The direct
compiler's trace has the successive state-local costs 60,60,45,100,140,
summing to 405; its observer reports state 2, head 1 and blank tape.
Pitt's trace consumes ten marbles because the four ordinary pairs plus
the terminal pair each use two releases.

Thus on this literal S/L-basis comparison the Direct cell uses 15.3%
fewer retained sites and its trace 35.7% fewer S/L crossings. In the
double-switch basis the corresponding literal comparison favors the
Bickford reconstruction (108 versus 183 sites, 315 versus 405
crossings). The result is conditional on the given compilation and
literal basis conversion, not a claim of hardware-independent
efficiency. Passive rails, merges, physical crossover geometry,
supports, elevation restoration, release connectors, timing and energy
are not included. Pitt's 24 phases cannot be numerically compared with
either switch-crossing count.

*Mechanization:* ResourceComparison.native_counts,
pair_context_iff, substituted_sites, footprint_comparison;
Flat.nativeBoard_checked, translatedBoard_checked,
translatedBoard_contract, translated_cut_rejected;
UMCObservable.DirectCompiler.unary_trace;
DirectObservable.unary_observation; PittRefinement.unaryOne_halt;
ResourceBounds.bick_local_exact, umc_local_exact, changed_mixed_every,
unchanged_mixed_every, bick_path_formula, direct_path_formula.

## 7. Formal artifact and limitations

The accompanying development separates four levels: typed component tables
and fixed wires, abstract successful histories, native microstep
contracts, and source-level observation and capacity arguments. The
external observation is proved from native terminal data rather than
a source interpreter's predicted answer. Finite concrete certificates
validate port ranges, the uniqueness of transition rows, the store and
exact first exit; in particular a successful claimed trace cannot
omit premature termination or a missing native step. The general
parametric simulation theorem is not inferred from finitely many
certificate examples.

The build targets Lean 4.24.0. The repository contains an integrity
verifier that checks pinned source bytes, rebuilds the libraries and
audits theorem dependencies for nonstandard axioms. The original
fixed and direct UMC developments are retained, and annotations in the
common adapters erase to their native transitions. The Bickford and
Pitt modules identify the source-derived steps and the independent
reconstruction choices. Reproduction is from the prior-art directory
using the command python3 verify_integrity.py. Individual theorem
statements, the native modules and the JSON certificate data are
included. Kernel acceptance validates the stated mathematical transition
models; it does not certify that a physical object obeys them.

Several limitations are material:

- The quotient-projection theorem concerns strict exposed
  input-to-terminal histories under the branchless condition, not
  equality with the unrestricted whole quotient language of [5],
  or every intended interpretation of the future-direction question.
  Effective discovery of finite residual quotients remains a natural
  direction. A supplied certified table can already be executed and
  verified with the requisite residual certificates. The successful-history semantics is deliberately not a
  complete semantics of deadlock, divergence or elapsed time.
- The substitution cost includes hierarchy events. General flattening
  with exact leaf-level costs for arbitrary hierarchical substitutions
  has not been established. Our concrete three-cell flat comparison
  is a specific checked expansion, not a universal flattening theorem.
- The Bickford reconstruction is our independent completion of its
  native mechanisms; we do not claim recovery of the full 2014 netlist.
  The Pitt phase proof is not a contact-by-contact model of the
  integrated single-hopper construction. A comparable full S/L
  expansion of Ani's generic simulator or Pitt's geared assembly is
  still to be established.
- The site counts are upper bounds for named compilations, not
  primitive minimality or an optimality result. A matched program
  family, direct general cost bounds against a comparable basis, or
  a restricted lower bound would establish a stronger resource result.
- Theoretical indefinite operation assumes enough storage and a
  suitable source of motion or replenished elevated marbles. No
  theorem here certifies a fabricated universal assembly, stock
  construction-kit compatibility, force/timing tolerances or collision
  behavior. The ideal model's storage extension is different from
  a child's physically adding a piece during a run.

Within these limits the results provide an explicit directed
language-composition law, a certified operational substitution law,
and native computational examples for which output and finite
capacity can be proved without erasing meaningful differences in
their mechanisms. They provide a foundation for future work on
constrained realizations and matched resource optimization, rather
than a new priority claim for universal mechanical computation.

## References

[1] N. Bickford. *Images from “Marble Runs and Turing Machines”*.
    Author's G4G11 account, March 25, 2014.
    https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/

[2] L. Pitt. *Turing Tumble is Turing-Complete*. Theoretical Computer
    Science 948, article 113734, 2023. https://doi.org/10.1016/j.tcs.2023.113734;
    author preprint: https://arxiv.org/abs/2110.09343

[3] H. Ani, E. D. Demaine, D. Hendrickson, J. Lynch.
    *Trains, games, and complexity: 0/1/2-player motion planning through
    input/output gadgets*. Theoretical Computer Science 969, article
    113945, 2023. https://doi.org/10.1016/j.tcs.2023.113945;
    author preprint: https://arxiv.org/html/2005.03192v2

[4] E. D. Demaine, I. Grosof, J. Lynch, M. Rudoy.
    *Computational Complexity of Motion Planning of a Robot through
    Simple Gadgets*. FUN 2018, LIPIcs 100, 18:1–18:21.
    https://doi.org/10.4230/LIPIcs.FUN.2018.18

[5] L. Chung, E. D. Demaine, J. Diomidova, D. Hendrickson,
    V. Hu, H. Layers, J. Lynch, R. Nag.
    *Gadgets and Gizmos: A Formal Model of Simulation in the
    Gadget Framework for Motion Planning*. arXiv:2612.10147v1,
    December 7, 2026. https://arxiv.org/html/2612.10147v1

[6] P. Katis, N. Sabadini, R. F. C. Walters.
    *Feedback, trace and fixed-point semantics*. RAIRO
    Theoretical Informatics and Applications 36(2), 181–194, 2002.
    https://doi.org/10.1051/ita:2002009

[7] N. Lynch, F. Vaandrager. *Forward and Backward Simulations. Part I:
    Untimed Systems*. Information and Computation 121(2), 214–233, 1995.
    https://doi.org/10.1006/inco.1995.1134

[8] D. Hendrickson. *Gadgets and Gizmos: A Formal Model of Simulation in
    the Gadget Framework for Motion Planning*. Master's thesis, MIT,
    June 2021. https://erikdemaine.org/theses/dhendricksonM.pdf

### Artifact theorem map

| Paper result | Lean declarations |
|---|---|
| Theorem 1 | IOLanguage.next_functional, realize_language, residual_native |
| Finite residual supporting result | FiniteResidual.finite_residual_iff, table_realizes |
| Theorem 2 | LanguageTensor.routed_run, run_routed, hidden_trace_iff, public_language_iff |
| Theorem 3 | DirectedQuotient.fromEquivalence, class_execution_iff, wire_roundtrip |
| Theorem 3a | ChungCompatibility.embedded_is_gizmo, ordinary_tensor_iff, ordinary_quotient_tagged, quotient_projection; ChungSeparation.total_separation |
| Theorem 4 | Substitution.crossing, undefined_no_boundary, context_iff; DirectedGizmos.positions_iff |
| Finite progress | Progress.classify, scan_classifies, checkLoop_sound, checkLoop_complete |
| Executable hiding | ExecutableHiding.finite_cross_iff, finite_hidden_eq, public_residual_bound |
| Observable simulations | Observable.observation_iff; BickfordObservable, PittObservable, DirectObservable, UMCObservable |
| Extensible finite memory | MemoryFamily.every_finite_prefix, literal_extension and native instances |
| Common source and halt | CompareSources.two_carriers_same_prefix; CompareHalts.both_halt |
| Common-basis resource witness | ResourceComparison.footprint_comparison, Flat.translatedBoard_contract |
| Parametric row and path costs | ResourceBounds.bick_local_exact, umc_local_exact, changed_mixed_every, unchanged_mixed_every, bick_path_formula, direct_path_formula |
