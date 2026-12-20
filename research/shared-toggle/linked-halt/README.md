# Linked writes, actual stop and two decoded outputs

One fixed encoded program executes the prior Q/X/Y branch, then runs
a protected terminal pass: a real H production, a pad, and paired
ONE and END data. The early-terminal inscription places H/PAD/ONE/END
first in the alphabet and leaves every source rule unchanged from the
initial frozen inscription. In the pinned 7×4 table q3 reading 0 has
no transition. The observer does not change instructions or stop at
a ready image.

| Inscription | Input right count | Result | Table moves |
|---|---:|---|---:|
| Original order | 0 | step cap, after all source checkpoints | 60,000,000 |
| Original order | 1 | step cap, after all source checkpoints | 60,000,000 |
| Early terminals | 0 | actual halt, decoded ONE, END | 20,117,359 |
| Early terminals | 1 | actual halt, decoded END | 29,637,774 |
| Early terminals, initial-length memory | 0 | capacity, not halt | 587 before exit |

The original inscription also reached right capacity after 25 moves with
initial-length memory. A cap is not a divergence claim. The new inscription
was frozen prospectively after recording both initial caps. It changes
code lengths of ordinary symbols as well, so the test does not isolate
the cost of one individual symbol. Exact checkpoints, raw terminal suffixes
and capacity coordinates are in the receipts. These are finite table traces,
not compiled marble runs, a proof of general halting correspondence, or a
demonstration of physical return.

```sh
set -o pipefail
here=$PWD
root=/path/to/umc
sha256sum -c frozen.sha256
sha256sum -c early.sha256
(cd "$root" && sha256sum -c "$here/upstream.sha256")
PYTHONDONTWRITEBYTECODE=1 python3 run.py "$root" | cmp - receipt.jsonl
PYTHONDONTWRITEBYTECODE=1 python3 early.py "$root" | cmp - early.jsonl
```
