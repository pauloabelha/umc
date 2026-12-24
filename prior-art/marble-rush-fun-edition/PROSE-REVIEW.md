# Prose review (24 December 2026)

The editorial pass uses several independently written FUN papers rather than
trying to imitate any individual author. Original sources reviewed:

- Demaine, Grosof, Lynch and Rudoy, [FUN 2018](https://doi.org/10.4230/LIPIcs.FUN.2018.18):
  the introduction moves from the scientific question to an explicit gadget
  model. Define our room and its exposed state before using it in later proofs.
- Abel and Hendrickson, [FUN 2024](https://doi.org/10.4230/LIPIcs.FUN.2024.1):
  the distinction between the actual game and a theoretical variant is
  central, not a footnote. Make the conditional nature of our toy claim
  visible from the outset and maintain it in the conclusion.
- Oka, [FUN 2026](https://doi.org/10.4230/LIPIcs.FUN.2026.36):
  separates constructive results, implementation-specific assumptions and
  resource limits. Explain the two quantifier levels and the finite-capacity
  exit before discussing computational cost.
- Almanza, Leucci and Panconesi, [FUN 2018](https://doi.org/10.4230/LIPIcs.FUN.2018.4):
  concrete rules establish what the transport, routing and terminal condition
  mean. Preserve a complete mechanical vocabulary and explicit contact traces.

The manuscript's own narrative is the shared bit: count, discover why the
same fork cannot identify both requests, introduce a material distinction,
wait for the second meeting, prove the local contract and show why the two
phase bits cannot be collapsed. Then use that contract to build the counter
and progressively more capable computers. The pass replaces compressed
telegraphic transitions and unnecessary defensive wording by explicit
subjects, verbs and logical dependencies. Mathematical hypotheses, counts,
figures, the formalisation, exact circuit tables and bibliography are
retained. The title names the mathematical model, not a stronger unverified
claim about the commercial product. The abstract remains the independently
reviewed version. The direct-read minimum is not a universal lower bound
over all possible rocker mechanisms.

The separate Libbey supplement is preserved outside the manuscript; the
new finite exclusion search is not treated as an established Lean theorem.
No submission or third-party communication was undertaken.
