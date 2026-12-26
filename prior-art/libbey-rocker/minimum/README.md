# A kernel-checked finite lower bound: proof architecture

The goal is to replace the previous independent exhaustive C++ and Python
search exclusions with a Lean proof of the same **ideal** fixed-wiring
statement, without a native computation axiom or a guessed bound. The
mathematical model has one control token, two inlets per rocker, four
outlets per rocker, three distinct terminal labels and static wires.
Ready encodings are distinct singleton bit vectors. Nothing is asserted
about geometry, timing, stock components, other vocabularies, or multiple
tokens.

The proof is organized in the order in which a reader needs it.

1. `LowerBound.lean`: the two-input contact function agrees with the
   input-selected write and old-bit-selected output of the patent.
   `full_implies_search` proves that an accepting total wiring is included
   in the lazy search which fixes an outlet only when first encountered.
   This does not rely on searching every complete wiring.
2. `Routes.lean`: independent, unbounded inductive first-exit semantics.
   A route with a repeated complete pair (inlet, retained store) would
   have two different first-exit lengths, contradicting determinism.
   A route therefore has distinct internal configurations. The explicit
   finite cover has 4 configurations with one rocker and 16 with two.
   `Realizes.checked` transfers any four valid calls to the Boolean
   validator using a sufficient fuel bound (20 or 68, including one
   boundary bookkeeping operation per call).
3. `Normalize.lean`: XOR the state labels and rename corresponding
   inlets/outlets on every rocker. This transforms any choice of ready-0
   bit vector to zero; the exact contact conjugacy and route
   correspondence are theorems. Terminal labels are unchanged.
4. `Relabel.lean`: exchange the two rockers, or exchange the abstract
   zero and one names (relabel the two sense terminals, normalize again
   and reorder four independent call obligations). Both operations
   preserve existence of a realization.
5. `Canonical.lean`: choose the first rocker as the sense site and the
   lexicographically smaller inlet pair of the two abstract encodings.
   Lean proves all 36 normalized configurations fall into ten
   representatives, and proves that a realization of any original
   configuration yields one of its chosen representative. Thus the
   remaining finite search consists of ten closed Boolean propositions.
6. `cases/`: ten individual certificates proved by kernel reduction
   (`rfl`, not `native_decide`). Splitting the cases is not a new
   mathematical assumption; it bounds resources in the Lean process.
7. `Witness.lean`: checks the actual three-rocker fixed netlist using the
   *same* unbounded `Route` relation as the negative result; the four
   witness paths list complete (port, retained-state) configurations.
8. `Final.lean`: closes the exact one/two-site exclusion, combines it with
   the three-site witness in `minimum_three` and prints dependencies.

Run `LEAN=/path/to/lean ./check.sh` with Lean 4.24.0. The separately
archived C++ and Python searches remain independent controls. For
infinite visits, the checker is not claiming a halt: a repeated full
configuration proves that a finite first exit cannot occur. The result
does not cover larger families of ready encodings, auxiliary state or
nondeterministic wiring.

## Failed proof-engineering paths

An initial closed reduction of all 36 normalized cases used too much
memory when four checker processes ran in parallel (some were killed).
The ten-orbit reduction is a proved mathematical symmetry, not omission
of difficult cases. A provisional bitvector SAT formulation was
abandoned: a small independent Lean 4.24.0 `bv_decide` check reports
`Lean.ofReduceBool` and `Lean.trustCompiler` in its dependencies, outside
the project's stipulated standard-axiom allowance. No generated proof
from that tactic is used. No failed candidate changes any acceptance gate.
