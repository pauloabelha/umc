# Two parity paths through the historical write-right construction

One fixed fixture program transcribes the write-zero, move-right phases
in [Minsky §14.6](https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf).
The fixture pads unused exits with doubling rules and defines one unique
halt production, not reached in either case. It is not a general compiler.

| Input | Re-entry | Tag steps | Table moves | Minimum observed queue length |
| --- | --- | ---: | ---: | ---: |
| A a B b | A0 a0 B0 b0 | 6 | 476308 | 3 |
| A a B b b b | A1 a1 B1 b1 | 7 | 425945 | 4 |

At all thirteen positive source transitions the first matching structural
ready image agrees with the independent source interpreter. The observer
looks at the preserved program, zero scratch, q2 at the head, and canonical
queue encoding before examining expected symbols. The table itself never
uses a detector. Neither case runs to halt or executes the compiled
marble graph. The length-three state rules out an invariant requiring
four symbols at every intermediate boundary, not a weaker no-singleton
invariant for a proved reachable compiler domain.

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 verify.py /path/to/umc | cmp - receipt.jsonl
```
