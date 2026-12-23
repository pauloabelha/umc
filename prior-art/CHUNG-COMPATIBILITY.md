# The ordinary gizmo language and deterministic I/O wiring

## Result and its provenance

`PriorArt.ChungCompatibility.quotient_projection` is an exact
compatibility theorem **for finite, successful, single-token public I/O
histories**. It compares an operational deterministic network with the
ordinary traversal-language operations of Chung et al., after a precise
embedding of the local language and restriction to strictly typed
transactions. It is not a theorem about all motion-planning goals.

The starting point is the I/O-gadget question in [Chung et al.,
*Gadgets and Gizmos*, §6.2 (arXiv:2612.10147v1, 7 Dec 2026)](https://arxiv.org/html/2612.10147v1#S6.SS2).
The same question appears in [Hendrickson's 2021 MIT thesis, §7.3,
printed p.83](https://erikdemaine.org/theses/dhendricksonM.pdf#page=83).
The thesis abstract mentions I/O simulation, but its contents and body
leave this issue as a future direction; the abstract alone is not
proof that the extension was established there. We make no claim that
these sources exhaust the literature.

The connection convention addressed here is the one-inlet-per-connected-
class rule of [Ani et al., *Trains, Games, and Complexity*, §1.2](https://arxiv.org/html/2005.03192v2).
Their deterministic primitive transitions are total; our mathematical
statement allows partial transitions as well. This distinction matters
for feedback. Ani §1.5's simulation conventions also require distinct
interface locations. We explicitly say when that assumption is present.

## Statement

Let the set of original locations be `Site × (I ⊕ O)`, with inlet and
outlet tags retained even when the numerical port names coincide. At
site `j`, a deterministic partial component has a crossing function
`I → S → Option (O × S)`. The initialized strict language `L_j` consists
of all finite histories of successful local crossings. Each event carries
an input and its observed output, but no choice of hidden destination.

1. Embed `L_j` into an ordinary location-pair language `G_j` by allowing
   each strict event to go from its tagged input to tagged output, and
   allowing arbitrary inert original-location self-loops. Such a loop
   is the identity on local state. There are no other original events.
2. Form the ordinary indexed tensor `T = ⊗_j G_j` on disjoint original
   locations, as in Def. 3.10 of Chung et al. Every original traversal
   is on one site, and its projection to each site is locally legal.
3. Let `r` be an arbitrary equivalence relation on original locations,
   subject to the requirement that one class contains at most one inlet.
   Form its ordinary quotient `Q = T/r`, using Def. 3.11: project each
   endpoint to its class, then close under adjacent transitive contraction.
4. Select an external entry map `e : J → Site × I`. A public output is
   a terminal class, namely a class containing no inlet. The type `E`
   of outputs is *exactly* that subtype of quotient classes. An output
   class cannot also be an input class. Let `P` contain the exposed
   input and terminal locations. These are the locations at which
   the strict history is observed.
5. Let `B` be the directed network of the original components, with
   routing induced by `r`: after a local output, its class directs the
   token to its unique inlet, if present, or to its terminal class.
   The network's hidden component runs to the first terminal class;
   if no finite terminal arrival exists, no successful output is defined.

For every finite strict external history `h : List (J × E)` and every
initial site store `s`, let `α(h)` map each event to its input class and
terminal output class. Then

```
α(h) ∈ (Q restricted to P)  iff  accepts (hidden B e) s h.
```

Because `α(h)` uses only locations in `P`, the explicit ordinary
subgizmo membership predicate (Def. 3.14) contributes only a tautological
endpoint condition on the left. The tested Lean declaration is stated
as membership in `Q` at the mapped history, rather than redundantly
encoding this condition. If `e` is injective, the induced map from
`J ⊕ E` into quotient locations is injective (`public_locations_distinct`).
The theorem itself also permits aliases in `e` but those are not
port-distinct physical interfaces.

In Lean the class type really is `Quotient r`; `quotientRouting` and
`quotientExits` construct the routing and exact output labels. They do
not assume the answer to the membership question. The generic precursor
`ordinary_restricted_execution_iff` uses an admissible class map and
exact terminal labels; the actual quotient specialization discharges
these conditions. The witness construction uses classical choice, not an
executable routing inference algorithm. The theorem applies to arbitrary
site types with decidable site equality and finite histories; it gives
neither finite manufacturability nor a decision procedure on infinite
networks.

## Why the correspondence holds

The proof separates five obligations, all established in Lean.

- **Local closure:** `embedded_is_gizmo` establishes both closure clauses
  of Def. 3.6. Adjacent genuine local events cannot be composable on
  original locations because their output/input tags differ. Therefore
  any local contraction combines an event with one or more inert loops;
  it preserves the strict sequence. `embedded_prefix` supplies Def. 3.9
  prefix closure of each `G_j`.
- **Ordinary tensor:** `ordinary_tensor_iff` proves equality with the
  separately defined, origin-tagged tensor representation. Every
  traversal of an ordinary tensor has a unique raw event of its site.
  Per-site projected original events must agree with the local witnesses.
  Erasing inert loops therefore yields exactly the interleaving of the
  strict local histories; it cannot create a transition forbidden at a
  site. `ordinary_quotient_tagged` transports the independently defined
  ordinary quotient to this raw-event witness language.
- **Contraction blocks:** by `contraction_blocks`, arbitrary finite
  adjacent transitive contractions of a projected sequence to `k`
  traversals are equivalent to a partition of the original ordered
  event list into `k` contiguous, nonempty composable blocks. A
  contraction fuses neighboring blocks; conversely each block collapses
  to one event. This is a direct formal elaboration of Defs. 3.11–3.12
  and Prop. 3.13, not a new discovery of contraction.
- **Routing:** in each block erase only raw original-location stutters.
  The remaining visits preserve the source and destination of the
  block. Their intermediate classes each have a unique inlet, hence the
  chain follows the actual static wire. A block cannot reach a terminal
  and subsequently make another real visit within that block, because
  a terminal has no inlet. At least one visit is necessary since distinct
  inlet and terminal classes cannot be connected by stutters alone.
  Conversely, a completed directed path gives precisely such a
  nonempty composable block even without any inserted stutters.
  `path_to_route`, `route_to_path`, `groups_to_expands`,
  `expands_to_groups` and `contracted_iff` formalize these steps.
- **Execution:** `DirectedQuotient.class_execution_iff` and
  `LanguageTensor.public_language_iff` establish that the directed
  block grammar and legal local tensor correspond to actual sequential
  executions, retaining the local states across separate public calls.
  Composing the equivalences proves `quotient_projection` in both
  directions.

The crucial bookkeeping distinction is between a *raw* inserted inert
self-loop and a genuine state-changing visit whose two projected
endpoints happen to be equal. The latter is possible when an outlet is
wired back to its own inlet. It must remain in the path and affect its
local state. The code preserves these origin tags until it erases only
truly inert raw events. Erasing every equal-endpoint projected traversal
would not be a valid proof.

## Relation to the basis theorem in the source

[Chung et al. §5.1](https://arxiv.org/html/2612.10147v1#S5.SS1)
already gives a detailed basis-based verification theory. In particular,
Def. 5.3(1) requires a basis expansion for any public traversal history;
(2) requires each basis path to contract to one public traversal; and
(3) excludes intermediate public locations. Thm. 5.4 says that the
simulated ordinary gizmo is the least gizmo containing the induced
NFA's language. Lemma 5.5 gives the legality condition for concatenated
basis witnesses. Lemma 5.7 already removes unnecessary original
traversals from minimum contraction witnesses, including inert
self-loops (under its residual hypothesis).

These results are important prior art for our proof technique. We do
not assert that `Groups` or `ClassExpands` is literally Def. 5.3's basis.
An internal route may return to the externally exposed inlet class
through a feedback wire, and then proceed to a distinct terminal. For
example, a local bit starts at zero; its inlet crossing flips zero to
one and returns to its inlet; the next crossing outputs to a terminal.
The two-crossing path is a strict single public transaction. It visits
a public input class in the middle, violating Def. 5.3(3), although the
ordinary quotient has a legal contraction to its input-to-terminal
pair. Add an ingress-isolation condition if a literal first-public-
boundary basis is required. Our theorem uses first *terminal* arrival,
not first arrival at any designated public location.

## Skeptical assessment and negative examples

**Strongest objection to novelty:** the source's Prop. 3.13 and Lemma
5.7 already supply the essential contraction-and-inert-loop reasoning;
its ordinary product and restriction are used without modification.
With the one-inlet condition, the route interpretation is an elementary
consequence of those constructions. The extension is thus best described
as an explicit, representation-independent, bidirectional compatibility
result (and a checked proof), not a wholly new algebra. A referee may
regard it as a straightforward special case of already established
language/feedback semantics. The genuine content is that the externally
filtered language is functional and arises from the *operational*
first-terminal executor without a hidden scheduler or extra acceptance
hypothesis. It is not obtained by defining the operational behavior to
be the filtered quotient. Nevertheless, it is the success-only aspect of
the I/O problem and is deliberately narrower than unrestricted gizmos.

**It is not equality of entire ordinary restricted languages.** Even an
identity input-to-output component permits an ordinary inert input
self-loop, but a strict I/O history cannot have such an event. The
subgizmo itself still permits those ordinary events; the filter is a
separate restriction on the alphabet of observations. More strongly,
let a component have two exposed inlets `i,j`, state `0` initially,
and exposed terminal outputs `o0,o1`. Connect one private outlet back
to `i`. At `i`, component A always takes the private outlet, setting its
bit to `1`; component B blocks. At `j`, both report their current bit
(`o0` or `o1`) and preserve it. Both hidden directed components have
exactly the same strict success language from the given initial state:
any number of `j→o0` events; `i` never completes. Yet the ordinary
quotient of A permits `[i→i, j→o1]`, while B cannot realize this history.
A noncompleting input has made a state change observable to a free-moving
ordinary agent. A deterministic single-token context cannot interrupt
that traversal and issue a subsequent call. This is a counterexample
to using our theorem as unrestricted contextual equivalence. It also
explains why the stricter ordinary basis theorem cannot simply be
applied without checking boundaries.

**Branchless wiring is essential.** If a class contains two distinct
inlets, ordinary contraction can choose either continuation. A
single-token deterministic routing function need not exist; see
`DirectedQuotient.bad_no_destination`. The theorem neither implies
arbitrary ordinary quotient determinism nor resolves the more general
protected-wire model raised in §6.2.

**Successful histories are not liveness or timed outcomes.** Deadlock,
divergence, resource depletion and an actual goal event inside an
uncompleted transaction are not distinguished. A total local gadget
can yield a non-total composite (wire an identity component into its
own inlet). One must separately prove termination for a desired total
Ani interface, and match goal and fault observations to its source
conventions rather than declaring every terminal a valid answer.
`Substitution` handles certified microstep first exits, frames and
no fabricated undefined-port exits; that is additional evidence, not
part of the ordinary gizmo theorem. This module says nothing about
collision mechanics, actuator energy, time or spatial realization.

## Reproduction and defensible paper claim

Run `lake env lean -DwarningAsError=true ChungCompatibility.lean`
in the prior-art Lean project after compiling its imported modules.
The file is checked with Lean 4.24.0; its fifteen `#print axioms`
reports contain only standard Lean axioms or are empty. No `sorry`,
new axiom, or physics premise is introduced.

Recommended statement: *For deterministic partial I/O components and
branchless connected-class wiring, the strict public completed-history
semantics equals the successful input-to-terminal restriction of the
ordinary gizmo tensor and quotient. This provides one explicit answer
to the I/O-gadget question posed in §6.2 of Chung et al., with a
machine-checked proof and explicit limits.* Do not present this as a
solution of all their future directions, nor claim that the 2021 and
2026 references prove global priority. A stronger contribution would
combine the correspondence with typed noncompletion distinctions,
congruence in the correct contexts, and certified source-specific
finite and extensible-memory constructions; novelty should be judged
on those exact additional theorems.


## Additional kernel-checked separation

`ChungSeparation.separation` proves the earlier blocked-versus-loop example.
`ChungSeparation.total_separation` strengthens it to two **total** primitive
components, both looping forever on input i: the first sets a retained bit,
the second leaves it unchanged. Their hidden public crossing functions agree
for every initial state and input (`hidden_total_equal`), but the unrestricted
quotient contains the history [i→i, j→o1] only for the first. This difference
survives even when both relevant invocations diverge, because ordinary gizmo
histories may interrupt a state-changing traversal at an inlet and then query
another port. The strict completed-history theorem deliberately does not
identify such interrupted executions. The Lean nonmembership proof uses an
inductive safety invariant over original arc projections and contractions.

## Stronger separation: every call finishes

The independent review yielded `ChungTerminatingSeparation.terminating_separation`.
Two total primitives have identical hidden crossing functions at every input
and retained state, and every external call completes in at most two primitive
visits. At input i, circuit A from bit 0 loops once while writing 1; its next i
visit exits and resets to 0. Circuit B exits and resets directly. Both read the
bit at j. From initial bit 0 the unrestricted ordinary history [i→i,j→o1]
is legal only for A: an agent can stop at the revisited exposed input class
before the completed transaction resets the bit, then query j. The strict
token cannot interrupt that call. Thus neither primitive totality nor total
completion suffices to equate unrestricted histories. The Lean proof includes
bounded actual execution and an inductive nonmembership invariant. This
sharpens rather than retracts the strict-projection result; it is not a
refutation of Ani et al.'s simulation definition without reconciling their
mapped-location and feedback admissibility conventions.
