# Three exact Minsky 2-tag cycle boundaries

Start with effectively encoded source queue 1021 and productions
0→01, 1→102, 2→0, halt-letter 3. Use the pinned encoder once; execute only
the pinned table on a sparse signed tape. Each checkpoint independently
recognizes q2 with unchanged program, only zeros outside the program and
canonical suffix, and head exactly at the suffix start. The first positive
such checkpoint is compared with a separate source rule: delete the first
two letters and append the first letter's production.

| Scan | TM tick | Head | Decoded queue |
| --- | ---: | ---: | --- |
| Initial | 0 | 35 | 1021 |
| First | 1098 | 41 | 21102 |
| Second | 1593 | 52 | 1020 |
| Third | 3183 | 58 | 20102 |

This fixture exercises three distinct productions and both lengthening and
shortening. The digest includes 3,184 state snapshots. The observer rejects
dirty scratch, damaged program, and misplaced head; it accepts a different
well-formed queue (it does not search for the expected output). This is one
finite run of the **abstract table**, not a new compiled leaf, Lean theorem,
or Rapier demonstration. Positive re-entry is not proved for arbitrary
valid words and the halt and short-word semantics are outside the fixture.

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 verify.py /path/to/umc | cmp - receipt.json
```
