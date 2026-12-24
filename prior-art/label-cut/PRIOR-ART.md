# Selective entrance protection and directed label cut: literature positioning

The supplied independent review of the 39b729c manuscript proposes a
word-endpoint correction and a two-way directed minimum label s–t cut
equivalence. Its companion code was materialized exactly and independently
replayed: 32,768 table-mask-start triples and 127,884 graph-mask pairs,
all passing. These are finite checks, not a proof or priority claim.

## Closest established ideas

- [Zhang, Tang, Zhao, Cai, Li, *Approximation and Hardness Results for
  Label Cut and Related Problems* (2011)](https://pages.cs.wisc.edu/~jyc/papers/label-cut.pdf),
  §1: directed or undirected graphs with repeated edge labels, minimum
  selected-label cost separating source from sink, and interpretation
  as an implicit hitting set over paths. This is the known optimization
  problem. We do not claim to discover it. See also
  [Zhang and Tang (2019)](https://arxiv.org/abs/1908.11491) and
  [Zhang (2020)](https://arxiv.org/abs/2011.06204) for later complexity and
  approximation work. Costs transfer only under the exact reduction's
  declared representation.
- [Rohloff, Khuller, Kortsarz, *Approximating the Minimal Sensor Selection
  for Supervisory Control* (2006)](https://sites.rutgers.edu/guy-kortsarz/wp-content/uploads/sites/855/2022/07/Approximating-the-Minimal-Sensor-Selection-for-Supervisory-Control.pdf),
  §§4.1–4.2, Theorem 2: a bidirectional conversion between colored
  directed cuts and sensor selection for observability of discrete-event
  supervisory specifications. In one direction observability makes
  previously ambiguous transitions distinguishable; in the other, a
  product construction detects control conflicts. This is a particularly
  important precedent for **optimization of an automata interface via
  label cuts**. It is not our operation (moving selected public entrances
  away from feedback junctions while preserving every completed call);
  it invalidates any claim that the abstract reduction pattern is new.
  The concluding discussion also distinguishes a minimum unique
  controllable-event set for a specified language from harder sublanguage
  selection. Compare the quantifiers carefully; do not identify the
  two results.
- [Zhu and Yang, *Label Cuts in Layered Automata: Short Explanations for
  the Regular Constraint* (2026)](https://arxiv.org/abs/2610.00121), abstract
  and Theorem 1: finite layered-automaton explanation labels remove all
  transitions with that position/value pair; minimum explanations
  are label cuts. This is another exact automaton/label-cut interpretation,
  but for bounded words and disequality literals rather than indefinitely
  repeatable gadget calls and selective entrance wrapping.
- Chung et al., *Gadgets and Gizmos*, arXiv:2612.10147v1 §6.2, suggest
  diode protection for I/O gadgets; their ordinary traversal-language
  contraction is the exact model studied here. Bosboom's thesis §2.3.2
  already implements forced continuation by hiding joined locations.
  Our question is about a designated boundary and the minimum selected
  protection set, not inventing diode protection, recursive
  composition, residual languages or finite product reachability.

## Candidate contribution and claim restrictions

The relevant result is the literal gadget realization: optimum-preserving
correspondence with directed label cut, even for a growing explicitly
tabulated deterministic one-site core, a single terminal, every original
call completed in at most two visits, and identical completed-call
languages from every store. The uniform-vs-fixed-start distinction
does not require any difference in those strict languages. A lower
bound using a growing state/port table is not a fixed toy-kit primitive
hardness theorem, a physical cost bound or a result about arbitrary
rewiring. The proof of the reduction must be anchored in the actual
ordinary quotient and wrapper. The polynomial-size/algorithm proof
is stated separately from the Lean semantic bridge unless formalized.

A focused primary-source search found the preceding relevant, closely
related ideas, but not the precise two-visit gadget realization.
This is not an exhaustive priority survey or acceptance prediction.
