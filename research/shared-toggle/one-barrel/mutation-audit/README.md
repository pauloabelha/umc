# Can the one-barrel room lose a part?

The existing seven functional sites are B (barrel), X/L/R (three material
sorters) and C/H/D (three alternating levers). The experiment asks a narrow
but useful design question: can a single one of the five non-data auxiliary
sites be bypassed, with one additional wire change if necessary, without
losing the two-meeting contract?

We froze [the protocol](PROTOCOL.md) before running the search. For each
design, both fresh data bits are admitted. Boundaries and possible idle
returns are then closed under all S/T histories, including immediate
reuse. Each reachable active traversal is checked for all contact
orders, not sampled. A passing graph must terminate, retain its helper,
flip D exactly once by the correct marble and report the correct
first exit. The T protocol retains two barrel releases.

| Functional sites | Distinct candidates | Pass | Fail |
|---|---:|---:|---:|
| 7 (incumbent or one redirected wire) | 136 | 5 | 131 |
| 6 (one bypassed auxiliary, ≤1 redirected wire) | 1005 | 0 | 1005 |
| Total | 1141 | 5 | 1136 |

The incumbent has the shortest worst-case traversal among the five
survivors, measured in the contracted contacts of replay.py. It reaches
14 contacts on T, 4 on S (including possible concurrent pending helper
returns). The H return can instead pass through L or R, leaving two
additional reachable checkpoints and raising maximum T to 16. Either
arm sorter can send its helper through the other arm sorter, raising
maximum T to 15. All four changed designs retain seven sites.
There is no new smaller construction here.

Failure census: 29 cycles, 233 helper escapes, 193 wrong completed states
or event counts, 461 excess events, 220 wrong first exits. Each candidate's
concrete netlist and first rejection history is preserved in
`results.json.gz`. This includes, for example, bypassing X onto C or H
which confuses the two marble roles, bypassing an arm sorter which loses
the resident or control exit distinction, and forcing a phase lever in
one direction which loses the alternation needed for the second meeting.
The test is sensitive to idle pending returns and not merely the bit at
one isolated call.

## Reproduce

```sh
python search.py > /tmp/one-barrel-local-rewire.json
gzip -cd results.json.gz | cmp - /tmp/one-barrel-local-rewire.json
python verify.py
```

The independent verifier reconstructs the set of candidate netlists,
checks that every rejected witness begins at a reachable boundary and
replays all 1136 traces with a separate edge implementation. For each
of the five survivors it exhausts the augmented state graph with BFS,
then removes sinks to check acyclicity and compute the longest paths.
Python reference computation, not a new Lean theorem. No arbitrary
new initial phases, simultaneous multi-wire rewiring, different
component arrangements, other barrel laws, or physical layout, timing,
manufacturing, material discrimination or collisions are covered.
This is local architectural resistance to simplification, not an
absolute lower bound or stock-kit qualification.
