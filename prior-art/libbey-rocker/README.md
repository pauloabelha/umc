# A three-rocker historical comparator

This supplement compares different primitive vocabularies; it does not
alter the seven-site theorem or claim a physical computer using stock parts.
Source: Miles A. Libbey, [US 3,006,082 (1961), Fig. 12 and description](https://patents.google.com/patent/US3006082A/en).
The [original drawing](https://patentimages.storage.googleapis.com/c2/00/07/eebbf2c5a74460/US3006082.pdf#page=4)
shows a two-inlet, four-outlet rocker. We checked the patent's operation
description: the solid and phantom positions may be named 0 and 1,
respectively. A reports old position at C (0) or D (1) and sets 0;
B reports old position at F (0) or E (1) and sets 1. These are the
two opposite set switches. Libbey did not claim a universal computer
from this figure. Ani et al. [Corollary 2.10](https://erikdemaine.org/papers/GadgetsIO_TCS/)
already proves a general abstract simulation result covering this port law.

## A concrete small witness

There is one circulating control marble, no helper and no barrel.
Use three rockers D, P, Q with ready encoding of bit b equal to (b,0,0).
Sense enters D.A and through-toggle enters P.A. Every wire is fixed:

| Rocker | C | D | F | E |
|---|---|---|---|---|
| D | P.B | Q.A | P.A | D.A |
| P | Q.B | exit 0 | D.A | D.B |
| Q | exit 1 | through | D.B | Q.A |

The four first-exit contact sequences:

| Request / old bit | Contacts | Exit | Final retained state |
|---|---|---|---|
| S / 0 | D.A, P.B, D.A, P.B, D.B, P.A | 0 | 100 |
| S / 1 | D.A, Q.A | 1 | 000 |
| T / 0 | P.A, Q.B, D.B, P.A, Q.B, Q.A | through | 100 |
| T / 1 | P.A, Q.B, D.B, D.A, Q.A | through | 000 |

The explicit local transition and wiring, not a lookup of the requested
answer, produce these traces. Both auxiliary rockers return to zero.
Libbey.lean checks each trace by kernel reduction without axioms, then
proves call_correct and program_correct for arbitrary finite lists of
requests by induction. The latter uses only propext. This is a local
substitution theorem, not a new formalisation of the entire Ani theorem or
a mechanical demonstration.

## Exact small search, under explicitly stated model

For n identical ideal rockers, each of 4n outlets targets one of 2n
entrances or three distinct terminals. Merging wires is allowed. Two
distinct public input ports and two distinct concrete ready state vectors
are required; both request types must flip the represented bit, the sense
request exits 0 or 1 according to the old bit, and through exits at its
own terminal. There is no additional retained state, token, scheduler or
timing. A call finishes at its first terminal. Since the deterministic
internal state consists only of the current port and all retained bits,
revisiting that pair before any terminal implies an infinite loop.

Normalise any ready-0 vector to all zero by reversing the 0/1 names, A/B
inlets and corresponding outputs on each rocker whose ready-0 bit is
one. The local rule is "set to the inlet, report the old bit paired with
the inlet"; the relabelled local rule is identical. Relabel every wire
endpoint accordingly. External exit labels need not change. Thus
enumerating every wiring and inlet choice from all-zero ready-0 loses no
solution. The first successful sense fixes the other ready vector, which
must be nonzero; then require the remaining three calls.

search.cpp exhaustively checks all 625 one-rocker wirings and 5,764,801
two-rocker wirings, with every distinct entrance pair and possible ready
vector covered. Exactly zero pass. lazy_check.py independently branches on
outlets only upon first visit; each partial wiring represents all
completions, with the same explicit repeated-state rejection. Its branch
count need not match an enumeration that uses an alternative pruning order;
both reproduce zero survivors. Together with the Lean-checked witness this
is an exact three-rocker minimum in this **ideal finite wiring model**,
supported by executable exhaustive search. The original finite exclusion is independently reproduced in Lean in
[minimum/](minimum/README.md): `minimum_three` also proves the
unbounded first-exit interpretation and exact symmetry reduction to ten
representatives, then rejects each by kernel reduction. There is no
timeout assumption or compiler-trust axiom. There is no inference about other primitive laws,
nondeterministic routing, multiple marbles, hidden state, or non-singleton
ready encodings.

## Reproduce

```sh
lean -DwarningAsError=true Libbey.lean  # Lean 4.24.0
c++ -std=c++17 -O3 -Wall -Wextra -Werror search.cpp -o /tmp/libbey-search
/tmp/libbey-search
python3 lazy_check.py
```

Receipts are included. This is a concrete reason the FUN paper's
component-wise lower bound must be tied to its vocabulary: the Libbey rocker
already has two separately addressed inlets for the same retained state.
The toy-inspired ordinary lever does not. Real geometries would require
qualified handoff, cycling power and exact mechanical state persistence.
No prototype, collision simulation, lift or tile dimensions are supplied
by this comparator. No claim of new historical priority.
