# Rickard's monotone normalization

This formalizes the first lemma in [Conway 1987, §10](https://gwern.net/doc/cs/computable/1987-conway.pdf#page=17).
Given the original ordered program `f₀,f₁,…`, the normalized program is
`1/P, P f₀, P² f₁,…`. It uses the existing first-applicable FRACTRAN
reference evaluator rather than a new semantics.

1. At a clean payload x (coprime to P), the leading `1/P` is disabled.
   Multiplication by a power of P neither enables nor disables any original
   rule, because P is coprime to every denominator. Therefore **the same
   first rule wins, without sorting or deleting duplicates**.
2. A hit on zero-based rule index i produces `y P^(i+1)`, where y is
   the original result. The first rule now divides by P, **i+1 times**,
   then stops clearing at exactly y. Freshness of y follows because P is
   coprime to x, to the selected numerator, and hence to each divisor of
   their product. The proof gives the actual intermediate integer at every
   clearing step, so a transient tagged state cannot be a halt.
3. Strict ratio inequalities make the normalized list increasing in the
   order it was written. The proof uses cross multiplication on natural
   numbers, and includes a bridge from adjacent inequalities to
   `List.Pairwise`. `haltIff` preserves *and reflects* each final value
   at clean initialization: any normalized halt splits into the exact
   multiplication-and-clearing segments (or the shared no-rule halt).
4. The paper chooses a fresh prime. The proof also provides an explicit,
   possibly composite, coprime factor: if C is the product of all original
   numerators and denominators and b is a positive input-support base,
   choose `P = (C²+1)(bC)+1`. Divisibility makes it fresh and the size
   makes the ordering inequalities strict. The same P and normalized list
   work for every input `b^e`, including all `2^(2^n)` when b=2.
   This is not a claim for arbitrary payloads with other prime support.

The examples check a priority conflict (both rules apply; the first wins),
a second-position rule (two separate clearing steps), and a dirty start
where clearing does intervene. This project is independent of the
common-denominator/two-mask implementation and does not claim that
translation, general machine universality, or any physical result by itself.

Run `lake build` with pinned Lean 4.24.0. The clean build receipt records
the standard-axiom audit.
