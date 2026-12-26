# Mock FUN referee audit and related-work revision (24 December 2026)

This is an independent review pass by a separate AI reviewer, not external peer
review. Verdict: weak accept after targeted revisions **as an idealized toy
component theorem**; no stock-hardware qualification, publication guarantee or
global priority claim.

## Addressed proof issues
* V2 Theorem 2 required reporting overflow, but its literal wording did not rule
  out false-positive reports. V3 states exactly one positive-overflow arrival iff
  a request wraps; zero otherwise, one supplied marble per request. This matches
  the existing Lean count. Distinguish terminal control arrival from physical
  quiescence and room-local event counts from interleaving of other rooms.
* V2 Sections 2–3 and three-sorter lower bound withstand the mock proof audit.
  A new generic lemma in ControlPhase.lean establishes necessity of a reachable
  nondata lever on the control path: project onto the stateless sorter route
  since the final release and replay immediately after the first release with
  the helper frozen. Contradiction with data complementation. Combined with
  three-sorter necessity and the earlier 3-sorter/1-phase impossibility, this
  proves the global *site-count minimum within the specified direct-read
  architecture*, for arbitrary number of stateless sorters. Does not yet rule
  out 4-sorter/1-phase at seven sites. Full check.sh passes.
* Open hand-proof lead (not a claimed result): contract deterministic control
  sorter-only segments to B/P/D/exit. If there is just one phase P, its first
  control continuation must go to B and its other to t. Define F(b)=(b',p')
  by solo helper return from discharge with phase 1. It may visit P, unlike the
  three-sorter proof. Control-first runs iterate F until p'=1; opposite starting
  bit forces next successful terminal to complement. Mimic that same iteration
  with helper first from the ready second release to undo the write. Test this
  against arbitrary wirings, particularly helper P routes, and formalize the
  projection/finite replay before claiming separate phase-count lower bound.

## Source-grounded novelty audit
- Bickford 2014 original presentation/post: coupled switches and finite tape;
  explicit question about two marbles. https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/
- Pitt 2023 (preprint sections 4–6): independent tape, fixed universal finite
  control possible, one hopper and prescribed overlapping balls. https://arxiv.org/html/2110.09343
- Johnson 2019 and Tomita et al. 2020: publisher abstracts/metadata; Tomita full
  text paywalled. Distinguish finite complexity and unrestricted interactions.
- Alhazov, Freund, Ivanov, Verlan (MCU 2024, published 2025): publisher abstract
  explicitly finite board/bounded gear chains, unbounded marble supply and drop
  capacity. HAL ID hal-05091896 located but full text unavailable from HAL lookup;
  do not attribute detailed mechanism or exact proof not inspected.
  https://doi.org/10.1007/978-3-031-81202-6_5
- Ani et al. §5.4, Figures 41–42: van Laarhoven's Factorio travelling pair uses
  distinguishable items, filters, replicated synchronized splitters and grouper
  bounded separation. Closer than Fig.3(e) alone. https://arxiv.org/html/2005.03192
- Whitney's original MoMath Marbinary Counter: two-ball hold/dump trap and
  paddle switch, separation via S-track, one-way carry. https://momath.org/mathmonday/marbinary-counter/
- Patra 1995 thesis Ch.7 §§7.3–7.5, Patra/Fussell 1996: conservative joins,
  token-based FSMs. One control plus helper and barrel/sorter is a directional
  conservative join; a conditional 2x2 join can directly realize the S/T
  interface with a recycled state token. https://www.seedsnet.org/darshan/TechPubs/DarshanPatraDissertation.pdf
- Qi/Morita 2006: publisher abstract, universal synchronous reversible PCA from
  rotary elements and conservative join, implemented asynchronously. Full
  Japanese article not accessed; no more detailed claim.
- Lee et al. 2016 (Figs.1,3,13): 2x2-CJoin, pair synchronizer, reset after
  either emission order. Brownian search serves different progress guarantees.
  https://www.oldcitypublishing.com/wp-content/uploads/2016/11/IJUCv12n5-6p341-362Lee.pdf
- Peper et al. 2013 §4 Theorem 4.4/Corollary 4.5 and §5: structural deadlock
  obstruction for TP-Tria from T-elements, recovery by Brownian backtracking.
  https://doi.org/10.1145/2422094.2422097
- Frank 2017: reversible stateful unary routing, rotary and toggling barrier,
  avoids precisely timed particle collisions; different stronger primitives.
  https://doi.org/10.1109/ICRC.2017.8123659

The source comparison shows material differentiation, local rendezvous,
conservative state tokens and the abstract shared gadget are not novelties.
Our contribution is synthesis of that interface from the precise restricted
component vocabulary, reusable first-exit contract, and the tight lower bound.
Exact first priority is not established.

## FUN exposition exemplars
- Abel & Hendrickson, Baba Is Universal (FUN 2024), pp.1–5: prior informal
  construction distinguished from formal extension, explicit finite limits,
  fixed universal counter machine and precise source of infinity.
  https://doi.org/10.4230/LIPIcs.FUN.2024.1
- Yin & Churchill, A Programming Language Embedded in Magic (FUN 2024),
  pp.1–2: acknowledges previous universality, makes practical contribution
  and comparison explicit, provides concrete example and reproducibility.
  https://doi.org/10.4230/LIPIcs.FUN.2024.31
- Oka, Turing Completeness of GNU find (FUN 2026), §§1–2: exact permitted
  primitives and resource model, separate software versions, known reductions,
  finite examples, explicit caveats. https://doi.org/10.4230/LIPIcs.FUN.2026.36
- Almanza et al. FUN 2018, publisher abstract: differentiates finding a solution
  from checking a fixed layout; cited for colored routing, not a universality
  claim. https://doi.org/10.4230/LIPIcs.FUN.2018.4

The revised related-work section organizes the comparison by the source of
unbounded storage, local transport/state semantics, conservative rendezvous,
and negative results. It states exact differences, not superiority inferred
from noncomparable measures. The anonymous review PDF omits a direct personal
repository URL; an identity-free archived artifact would still be necessary
if the next call requires anonymous review. No next CFP or double-blind rule
verified. No submission.
