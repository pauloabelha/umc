# One flattened four-symbol q2 cell

This is **one** logical incoming control, q2 in Minsky Table 14.8-1,
compiled to 34 instances of the original Ani Fig. 3(e) primitive
with 102 fixed individual output wires. It is not the whole 7×4 cell.
The simulator never sees q2 or the table while routing. After static
construction all targets are physical ports or named exits. One tick
looks up the old state in one primitive, flips it, and follows the
selected output connection. Repeated calls preserve storage and all
auxiliary state; external injection at the ready boundary is a test
harness, not a routing scheduler.

| Stored symbol (binary) | Target symbol | Public exit | Primitive steps |
|---|---|---|---:|
| 0 (00) | y (01) | R2 | 76 |
| y (01) | 0 (00) | L1 | 76 |
| 1 (10) | A (11) | R2 | 80 |
| A (11) | y (01) | R6 | 62 |

## Relationship to the final Ani proof

[Theorem 2.9, Figs. 9 and 21–22](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf#page=19)
presents a general compiler, using a k-state threshold-chain switch
with dedicated setting lines and subsequently duplicating switch and
set ports. For fixed table arcs the old value is already distinguished
by a physical route, so this smaller special case uses binary bits and
complements only those required rather than building absolute setters.
It uses actual forward Fig. 15 pairs and Fig. 12 duplicated blind
lines, not the reverse Fig. 16. No theorem about general port counts
or optimality is inferred.

- Each primitive name is a site in wiring.json, with entries line and
  switch and independent outputs L, old0 and old1. A Fig. 15 pair
  stores one bit redundantly and has two switch entries. A line merges
  one entry's two exits. The Fig. 12 auxiliary pair starts solid and
  returns solid; it provides another independently addressed line.
- H uses one pair with three lines (six primitive sites). Its
  branch picks one of two restoring lines so the high bit is read
  nondestructively into its corresponding low-read inlet. H's third
  line is the R6 write.
- L0 and L1 each use one replicated-bit group with seven lines
  (14 primitive sites per group). Reader h first flips its *other*
  group via line 0, then takes its own group's read-switch; there
  are two restore paths (indices 1+2h and 2+2h), each through **both**
  groups, so capture of which reader and bit is retained by wiring.
  Indices 5/6 are R2/L1 writes. The physically merged 00/10
  continuations are valid because both require the same low toggle
  and same fixed exit.
- At the ready boundary both H payload bits agree; all four L
  payload bits agree; every auxiliary in every duplicator is solid.
  Exactly the correct memory or write effect and an intact auxiliary
  baseline are checked by comparing all 34 bits, not a decoded summary.

Run python3 q2.py > rerun.json; compare to trace.json. It runs four
consecutive calls from each of the four symbols (16 full traces, no
state reset within each sequence), checks each public exit and all
state bits, and disconnects one real initial wire as a negative.
wiring.json gives every physical port, wire and initialized bit for 00.
No Lean proof of this graph, mechanical port merge, 3D layout,
transport, or multi-input interpreter compilation is supplied.
