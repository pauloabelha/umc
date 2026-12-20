# Pinned interpreter: nonzero left counter

The same 7×4 table and fixed fixture program used for the earlier
zero-left traces now match both nonzero-left source runs (n=1).
The first structural checkpoint after each deletion matches the
independent literal tag recurrence: 11/11 for m=0 and 12/12 for
m=1. The exact table costs are 1,057,520 and 1,024,211 moves. The
minimum source queue lengths are 6 and 8 respectively. Both runs
re-enter, neither halts. This finite bridge checks an actual left-block
sweep; it is not the general proof that arbitrary source operations
compile to the table, and no marble route or collision model was run.

From this directory:
```sh
sha256sum -c frozen.sha256
root=/path/to/umc
(cd "$root" && sha256sum -c /path/to/this/directory/upstream.sha256)
PYTHONDONTWRITEBYTECODE=1 python3 probe.py "$root" | cmp - receipt.jsonl
```
