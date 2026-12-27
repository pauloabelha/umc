# A two-wire error cannot hide on the fixed six-switch board

The single-wire audit established that no individual redirect preserves
the four-exit shared-register contract. Can two mistakes compensate for
one another, or can two coordinated redirects reduce the crossing cost?
This is a finite search around the existing board, not synthesis over
all six-switch boards.

## Fixed search space and acceptance

Leave the 18 output wires, 12 entrances, four terminal names, two public
entry ports and canonical physical pose encoding unchanged except for
exactly two distinct wire destinations. Each changed destination can be
any of the 15 other legal destinations. This enumerates
choose(18,2) × 15² = 34,425 distinct boards.

All eight INC/DECJZ requests on values 0–3 must reach the required
first terminal and retain exactly the expected six poses, including both
temporary markers back at zero. A repeated full nonterminal
configuration is a cycle certificate; no timeout is considered failure
evidence. The cost objective, if a correct neighbor exists, is total
crossings across all eight equally weighted requests, then worst-case
crossings. The source board takes 36 total and 12 worst-case crossings.

## Results

| First failing request | Boards |
|---|---:|
| Wrong terminal | 23,539 |
| Wrong retained state | 9,183 |
| Repeated nonterminal configuration | 1,703 |
| All eight requests pass | 0 |
| **Total** | **34,425** |

The source-pinned JavaScript engine executed the actual transitions.
An independent integer-pose Python implementation enumerated the same
space and agreed on the first-failure counts. Thus the computational
evidence is that no alternative board satisfying this exact interface
and initialization has Hamming distance 1 or 2 from the source board.
This is local error-detection evidence; it is **not** a claim of globally
minimal hardware or a mechanized theorem for the two-wire cases. The
single-wire result has a separate Lean audit. There are no positive
two-wire witnesses to optimize or replay.

For an L1 check, the first failing mutation for each of 153 distinct
wire-index pairs was replayed under two fixed and ten seeded scheduler
policies: 1,836 finite native replays, 6,684 crossings, 48,839 contacts
and 1,729 outstanding debt. This is a sample of the failed boards,
not exhaustive physical validation. The simulator checks prefix events,
retained state and accounting; cycles are detected in the ideal model.
Stock mechanics, geometry, tolerances and lift returns remain open.

## Reproduce

Run in this directory:

```sh
node search.mjs > results.json
python check-independent.py
sha256sum -c SHA256SUMS
```

The source blob hashes are checked before execution. The canonical
course, circuit, runtime and CPU are unchanged. Future optimizations
must change more than two wires or alter the design; do not infer
anything about larger neighborhoods from this audit.
