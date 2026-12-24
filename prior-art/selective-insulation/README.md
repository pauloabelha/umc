# Selective insulation: residual languages versus hitting sets

**Scope:** ideal discrete operational paths, not collision physics. The
published-style tagged contraction correspondence for this selective
wrapper is the next obligation. The previous full-insulation theorem
remains unchanged.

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
  quotient is still to be completed. Fixed start is essential: uniform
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
