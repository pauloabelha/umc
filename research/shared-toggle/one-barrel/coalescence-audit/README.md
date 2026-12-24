# Pairwise coalescence of one-barrel room sites

The seven-site room has separate material sorters for first dispatch and for
the two branches of the data lever, plus two phase levers. Can two interfaces
share one physical site without losing a necessary distinction? This
experiment extends the previous fixed-outlet deletion screen: the shared
site can have any pair of outgoing destinations, and one other wire can change.

The frozen protocol (local commit 8ca4e9e6642f343d885488aaf20aa6d68ec2407a)
keeps the actual two-marble dynamics and the entire previous acceptance
contract. No timing assumption, helper replacement, hidden storage, or new
initial phase is introduced. Results:

| Outcome | Count |
| --- | ---: |
| Distinct six-site netlists | 28,795 |
| Accepted | 0 |
| Rejected | 28,795 |
| Duplicate enumeration origins | 41 |
| Cycle | 2,562 |
| Helper escaped | 1,713 |
| Wrong completed state or events | 2,043 |
| Wrong event count | 11,274 |
| Wrong exit | 11,203 |

Every rejected netlist has a concrete reachable boundary and a failure trace.
The independent verifier generates the candidate set without importing the
search generator and validates all 28,795 boundary reachability and trace
witnesses using the separate mutation-audit transition executor. The original
seven-site topology remains a passing witness under the earlier audit.
This is a finite negative result for coalescence near that topology, not
a lower bound on all six-site mechanisms, not a Lean theorem, and not
a collision demonstration. In particular, exactly two barrel tips and
no idle data contacts are part of the chosen protocol, not universal
requirements for implementing a shared toggle.

Reproduce with Python 3, from this directory:

    python search.py | gzip -n -9 > /tmp/coalescence.json.gz
    cmp /tmp/coalescence.json.gz results.json.gz
    python verify.py

Uncompressed SHA-256:
3056caed647694b10e7ff70134322608f792a92d47aa247fe413b29e1cbf63b4

Compressed SHA-256:
0ce21c09aa20a8a88daba7a36a981c8d27353c90bd729a2ac63a702727eccf1e

Next: test whether the relevant interface distinctions are forced by the
two-meeting protocol under explicit structural hypotheses, rather than
mistaking a growing list of nearby failures for global minimality.
