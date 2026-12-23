# A stateless entrance makes the full ordinary boundary language sound

## Result

The terminating separation in `ChungTerminatingSeparation.lean` is a
**fixed-boundary** statement. It is not an impossibility of translating
directed I/O gadgets into ordinary gizmos. Here is a constructive remedy.

Let a deterministic branchless circuit have named entrances and terminal
outputs, each of which is an actual port class. Its ordinary restricted
boundary language is obtained using the original ordinary tensor and
quotient/contraction, without a new execution rule. Call an entrance
*insulated* if no component outlet is connected to its class.

**Theorem.** For insulated entrances and inlet-free terminals the entire
ordinary language over these public locations equals the language of
completed directed calls with arbitrary inert self-loops inserted at public
locations. The statement is for all finite histories, not just a bounded
search or strict input-to-output subset. Distinct public entry names require
distinct public inlet locations. Output labels must represent actual terminal
port classes; a nonexistent port cannot supply an ordinary stutter.

**Construction.** For a general circuit, add a fresh stateless one-way
identity component at each named entrance, exposing its inlet and wiring
its outlet to the original inlet. Internal wires stay exactly where they
were; feedback to the old inlet cannot arrive at the new public inlet.
Every genuine complete call uses exactly one additional primitive visit, and
zero additional varying retained bits. The fresh components' retained values
are preserved, and the same original final state and output are obtained.
This is an ideal crossing count, not a physical timing or geometry claim.

## Proof

1. Expand an ordinary quotient witness into original tagged events and
   partition it into nonempty contiguous composable blocks, as checked in
   `ChungCompatibility.contraction_blocks`.
2. A block ending at an insulated inlet contains no genuine visit: no
   genuine last visit could reach that inlet. Only original inert stutters
   remain, so its start and end coincide. A block starting at a terminal
   likewise has no genuine first visit, so it too is inert.
3. The only other public block starts at an inlet and ends at a terminal.
   The actual events, after removing inert stutters, form the original
   directed route, not a chosen neighbor or a separately specified function.
4. Concatenate the real visits and recover the completed history from the
   tensor. Conversely, expand each completed call into its real primitive
   visits and insert an original-port stutter for each decorated idle event.
   Thus both inclusions hold.
5. For the explicit wrapper, primitive advance commutes with embedding every
   original position and retained store into the enlarged circuit. An
   entrance advance is exactly one identity crossing, after which the
   commuting run theorem applies. A terminal run cannot have length zero at
   a fresh inlet. Both directions of the completion equivalence follow,
   and induction over calls proves language preservation.

The Lean implementation uses uniform sum-typed ports. Unused tag
combinations are undefined; their static wires never arrive at a public
wrapper inlet. At the actual valid ports the identity component is always
traversable. The proof does not require an extra varying bit, a dynamic
rewiring operation or an observer to choose the next step.

## Declarations and regression

- `BoundaryInsulation.insulated_ordinary_iff`: exact full restricted
  ordinary language, with explicit port representatives and contraction.
- `BoundaryWrapper.wrapped_run`, `wrapped_completion`, `wrapper_trace`:
  the actual one-visit identity wrapper and exact native run equivalence.
- `BoundaryWrapper.wrapper_language`: constructive complete-language
  reduction to the old hidden completed behavior with inert public loops.
- `BoundaryWrapper.Regression.separation_removed`: the two terminating
  counterexample circuits, formerly unequal ordinary languages, now have
  equal whole public languages under their respective wrapped interfaces.
  `old_witness_now_rejected` checks the exact former distinguishing history
  is rejected by both wrapped circuits. Their old fixed-boundary
  separation remains valid.

## Relation to primary sources and claim boundary

[Chung et al., Gadgets and Gizmos](https://arxiv.org/html/2612.10147v1),
§5.1 Definition 5.3 already requires basis traversals to avoid internal
visits to public locations; Lemma 5.7 removes inert original loops in
minimal contraction witnesses. Their Theorem 5.45 uses the stateless diode
as a basis for unchanging gizmos. The identity line used here is precisely
the familiar directed diode with a single input and output. Our result
derives the needed completed-history restriction from an explicit
one-diode-per-entry construction in the deterministic branchless setting
and proves exact retained-state/crossing preservation. It does not invent
the diode, the general idea of avoiding public intermediate locations,
or ordinary language contraction.

[Bosboom, Exhaustive Search and Hardness Proofs for Games (2020),
§2.3](https://erikdemaine.org/theses/jbosboom.pdf#page=24) already represents
gadgets by traversal automata and implements combining/interleaving,
connecting and transitive closure on those automata. This is relevant
prior art for the language algebra, not just for the material devices.

Chung et al. also explicitly suggest diode protection for input/output
gadgets in §6.2 when discussing pairwise connections. We therefore
treat the wrapper result as a precise constructive instance of that
suggestion, not as discovery of diode protection. Their Theorem 5.4
and Corollary 5.6 give the usual basis-language route for finite regular
gizmos. The direct Lean proof checks the exact tagged quotient relation
and resource cost. See [independent review](FUN-REFEREE-REVIEW-DEC23.md).

The theorem gives a stronger restricted affirmative answer to Chung
§6.2's deterministic I/O question: a complete I/O behavior can be embedded
in the ordinary gizmo language after a bounded static interface change.
It still does not identify unmodified ordinary languages, encode
progress-sensitive outcomes (an invisible blocked call and an invisible
divergent call may both lack a completed traversal), prove multi-agent
simulation, guarantee timing or physical feasibility, or resolve every
meaning of the open question. It clarifies why the fixed-boundary
counterexample and a constructive embedding coexist.

For the manuscript, present the separation and its remedy together.
Do not claim novelty of generic automata, the prior-art diode, or the
mathematical basis argument itself. A submission needs an independent
check of whether this exact specialization and its Lean certificates
are sufficiently novel; mathematical validity alone is not acceptance.
