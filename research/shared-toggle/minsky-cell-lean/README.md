# Kernel-side check of one literal Minsky 7×4 cell

This checks an ideal deterministic single-token graph, not collision dynamics,
any physical kit, or universal computation. Its input is the retained
physical-bit assignment for one ready symbol, plus one of seven fixed
inlets. Each leaf takes the indicated entrance, flips only its own bit,
and selects its only fixed next edge according to the entrance and prior
bit. There is no transition-table call or operation decoder at runtime.

## Graph provenance and encoding

`export.py` extracts the existing `../minsky-cell/cell.py` graph; it checks
full symbolic wire equality (ignoring insertion order), seven exact inlets,
and the zero-symbol retained state against the earlier
`../minsky-cell/receipts.json.gz`. It verifies identical topology across all
four symbol initializations. It independently constructs the ready
assignments by site role: 42 main H/L leaves follow their corresponding
symbol bit; all 1,624 auxiliary (duplicator) leaves are true. This is
checked back against each compiler initialization, never a run output.

Numeric input ports are `2*site` (switch) and `2*site+1` (blind line).
Each site has exactly three enumerated outputs (old 0, old 1, line); the
4,998 physical transport edges are retained. Exit codes 3332–3341 are the
nine distinct direction/state outputs and halt. Power-of-two padding
to 2,048 tree leaves is an addressing representation only: no actual
wire targets padding, nor can the execution enter padding as a site
(any position ≥3332 is a boundary). `graph.json` SHA-256:
`5902970fc39db95ac28ed8ffc29c661dfbde2b28c0521b3e2a6706d844e3a9a6`.
`Graph.lean` SHA-256:
`a61dfc8e52e8540763134a6cf32eab715d16340746450b4f5e38e153953864ed`.
Serialization and checksum equality against the Python artifact is an
external check, not a Lean theorem about Python.

## Proof and reproduction

Run `bash check.sh` with Lean 4.24.0 and Linux `prlimit` on PATH.
`Fixture.lean` independently spells the expected 28 rows in state-major
order from [Minsky (1967), Table 14.8-1](https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=25). `Core.lean` stops at the *first*
boundary or on the 1,500-primitive-visit cap. Each check compares the exit
and the entire ready state (all 1,666 actual bits, including aux, plus
unchanged padding). Each `Arcs/Axx.lean` requests `decide +kernel` and
prints its axiom audit. `Check.lean` puts those facts into one quantified
theorem, `cellContract`, with an actual equality of final states rather
than only a Boolean observation. `Native.lean` now derives the same
whole-table Boolean theorem from the 28 kernel-checked rows. Its
`#eval` remains an independent executable diagnostic, not a proof
premise. The older compiler-trusted audit is preserved in history
and in the historical log files; it is not a current proof result.

Proof jobs are isolated per row because the monolithic 28-row reduction
hit a 4-GB address space cap. Generated `.olean` files and transient
logs are not source. Expected moves are indexed by row only in the
observer; the checked machine uses only position, old bit, and fixed
wire successor. The fixed-graph theorem does not establish the generic
compiler, arbitrary tape lengths, tag simulation/decoding, or hardware.

The next formal link is a *fixed-wire neighbor substitution lemma*: follow
each cell's verified internal path until the first public output, then
replace that output with the one prewired neighbor inlet (or an explicit
boundary trap), proving that all other cells' leaf assignments are
unchanged. This would let the finite-tape prefix argument use this
verified cell contraction, without asking the transition table where the
physical token should go.
