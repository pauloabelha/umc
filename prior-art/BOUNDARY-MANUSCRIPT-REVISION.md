# Editorial decision after the boundary-insulation theorem

The delivered 17-page FUN and 30-page student editions are correct
for their stated fixed-boundary comparison. They omit a constructive
solution that is now checked. Retain their immutable published-in-repo
snapshots. In the next revised editions, make the separation and
the remedy consecutive, so the reader cannot mistake fixed-interface
non-equivalence for a general impossibility.

## Suggested revised scientific contribution paragraph

At a fixed public interface, ordinary quotient languages can observe
a state-changing return to an entry that a deterministic completed
call hides. This is possible even when all calls terminate. However,
the discrepancy is removable by a static interface transformation.
Place one stateless directed identity before each public entry and keep
internal feedback attached to the old inlet. The entire ordinary
restricted boundary language of the transformed circuit is then exactly
the initialized completed I/O language with inert public self-loops.
The transformation adds one ideal primitive crossing to each call
and preserves the original retained state. We prove both the
separation and the constructive embedding in Lean.

## Candidate theorem for the scientific edition (after separation)

Let D be an initialized branchless deterministic input/output
network with named public entries and represented terminal outputs.
Construct D⁺ by putting a fresh diode in front of each public
entry, exposing its inlet and connecting its outlet to the original
entry. If L_IO(D) denotes the completed public
history language, and Idle(L) denotes insertion of
arbitrary inert loops at the disjoint public input/output locations,
then
**L_ordinary(D⁺) = Idle(L_IO(D)).**
The ordinary language here is restricted to the new public locations.
Each completed call is one visit longer, with the exact same original
retained state; the new components never change retained state.
The original source transition can be partial. In the strictly total
I/O setting the actual valid primitive ports remain total.

Proof: the wrapper entrance cannot be the target of any original or
new genuine exit, and a terminal cannot be the source of a genuine
visit. A nonempty contraction block from one public location to
another therefore either contains only inert loops (if its end is an
entrance or its start is a terminal), or it begins at an entry and
ends at a terminal. In the latter case the erased tagged block is a
directed completed route. Conversely each directed completed route
expands into original legal visits, and each inserted idle event has an
original-port representative. The ordinary tensor and adjacent quotient
contraction give both inclusions. The extra first primitive identity
visit and the lifted native-run equality identify the completed
language of D⁺ with that of D. Cite checked declarations
`BoundaryInsulation.insulated_ordinary_iff`,
`BoundaryWrapper.wrapped_run`, `BoundaryWrapper.wrapper_language`,
and `Regression.separation_removed`.

## Student illustration

Before: [public i] → [bit switch] → [public i], or → terminal.
The observer can interrupt at the public input and later query the bit.
After: [fresh public i] → [one-way identity] → [private old i]
→ [bit switch] → [private old i], or → terminal.
The old feedback did not move: only the public interface moved.
The same idea applies to every named entry, including j. An idle
observation at the fresh i cannot hide any real visit, since no outlet
leads there. The public j read cannot report a bit changed during an
interrupted call. Follow both original paths, then the wrapped
paths, and count the extra crossing. The regression rejects the exact
old distinguishing word on both wrapped circuits and proves equality
for every new public word.

## Scientific constraints

- The ordinary model and identity/diode are already in Chung et al.,
  §5.1 and Theorem 5.45. Add Bosboom's 2020 thesis §2.3 on
  automata-based gadget composition. The proof is a specialization,
  not a claim to invent the components or the general method.
- Do not assert equivalence of fixed-boundary ordinary languages,
  blocked/divergent calls, internal-goal geometry, multiplayer
  behavior, timing, or physical universality.
- Optional supplementary corollary: `GoalTerminalization` gives an
  exact finite designated-class first-hit reduction, not preservation
  of all post-goal traces.
- An independent reviewer should compare the precise new theorem to
  Chung Definition 5.3 and any simulation definitions in Ani before
  elevating it to a novelty claim. Future title and first ten pages
  ought to foreground both the obstruction and its bounded repair,
  with universality case studies as separate evidence.
