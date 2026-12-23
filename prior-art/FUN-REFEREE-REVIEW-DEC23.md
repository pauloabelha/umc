# Independent review of the boundary-insulation revision

23 December 2026. Scope: the mathematical manuscript and source baseline
`f5159fa`, not external peer review or a physical demonstration.

## Verdict

No fatal mathematical gap was identified in the scoped theorem or the
terminating fixed-boundary counterexample. The Lean statements check
actual tagged tensor/quotient histories, not just bounded sampling.
The reviewer found an important limitation to the originality claim:
Chung et al. explicitly discuss diode protection for input/output
gadgets. The paper should establish an exact constructive instance of
that suggestion, not claim invention of the idea.

## Corrections made

- [Chung et al., Gadgets and Gizmos, §6.2](https://arxiv.org/html/2612.10147v1)
  propose a deterministic input/output extension and specifically relate
  it to diode-protected connections. This is now acknowledged in both
  the introduction and related work.
- Their Definition 5.3 is a criterion for a basis, not a condition on
  every gizmo simulation. It excludes intermediate public locations.
  Theorem 5.4 and Corollary 5.6 supply the corresponding
  automata-based approach for finite regular local gizmos; Lemma 5.7
  eliminates inert stutters in minimal contraction witnesses.
  Theorem 5.45 establishes the diode as a universal primitive for
  unchanging prefix-closed gizmos. The construction here is a particular
  public entrance wrapper, with a direct tagged history proof and
  exact retained-state and crossing cost.
- [Bosboom, Exhaustive Search and Hardness Proofs for Games, §2.3](https://erikdemaine.org/theses/jbosboom.pdf)
  already interleaves elementary traversal pairs and connects ports by
  hiding joined locations and requiring continuation. This belongs in
  the closest conceptual precedent, not merely general background.
- `BoundaryWrapper.wrapper_language` assumes decidable equality of
  sites and entry names and an actual outlet witness for every terminal
  label. Its old entry map may be noninjective; the fresh wrapper
  entries are injective. The interface convention requiring distinct
  old entries is a harmless stronger specialization.
  The original store is arbitrary; wrapper states may be initialized
  arbitrarily and thereafter remain constant. `wrapped_run` and
  `wrapped_completion` establish exact one-extra-native-visit and
  same original final store/output, not a physical duration or
  an optimality claim.

Novelty beyond known basis reasoning is not established beyond this
precise scoped result and independently checked case studies. Do not
claim full solutions to the open question or priority over all prior art.

## Decisive next research question

Selective insulation: instead of wrapping every inlet, characterize a
subset of entries that suffices to obtain the same whole public
language. A candidate approach tracks genuine blocks ending at an
entry and tests whether their observations survive when that entry is
wrapped. The obstruction sets of separating witnesses might reduce
minimum sufficient insulation to a hitting-set problem. This needs a
proof of exact witness survival and a finite executable certificate
before any minimality statement. It is not a theorem of the current
artifact, and the manuscript does not claim it.
