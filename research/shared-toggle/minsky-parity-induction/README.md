# Arbitrary counters: first pass of Minsky's write-zero/right source construction

Use the actual four head productions of the write-right fixture in the
[preceding experiment](../minsky-parity/README.md): A→Cc, a→cccc,
B→S, b→s. The step relation reads the first symbol, deletes two, then
appends its production. No behavior outside these four rules is needed
for the proved pass. Lean checks arbitrary nonnegative n and m, including
both parity fixtures (n=0, m=0 and n=0, m=1).

Let X denote Cc and P denote cccc. The first pass starts with
A a^(2n+1) B b^(2m+1). The exact phase states are:

* After A: a^(2n) B b^(2m+1) X.
* After k of n a-pair deletions: a^(2(n−k)) B b^(2m+1) X P^k.
* After B: b^(2m) X P^n S.
* After j of m b-pair deletions: b^(2(m−j)) X P^n S s^j.

`sweep` proves the pair rule by induction, `firstPass` and `bPass`
instantiate it across their entry headers, and `fullFirstPass` composes
the two runs with precisely (n+1)+(m+1) steps. Every non-final state in
the derived trace has length at least two by the inductive `SafeRun`
constructor. The output has length at least three by
`fullFirstPass_output`. The proof does not cover the later parity
separation/selection passes, phase linking, the fixed 7×4 table, or halt.

Replay with Lean 4.24.0: `lean Phase.lean`. The two audited declarations
use only `propext` and `Quot.sound`.
