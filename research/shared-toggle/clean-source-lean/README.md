# One Lean source kernel for both rightward writes

`SourceMacro.lean` has one alphabet, rule table, step relation and
inductive trace. Only the first header production depends on the bit
being written. All lemmas for parity separation and selection work
under either rule set. The historical standalone proofs remain
unchanged as evidence registered with their own experiments.

Read `stackWord`, `writeRightEven` and `writeRightOdd` first. A word
records its two counts as pairs. If its right count is `2*k+p`, the
new right count is `k`, and parity `p` chooses the next headers. The
left count becomes `2*n+w` for written bit `w`. The trace takes
`5*n + 4*k + 2*w + p + 6` deletions. Every step in `SafeRun` has
two symbols available, by construction. The trace joins the first,
second, and third passes at literally identical words.

The kernel checks all sixteen ordered source rows for write-zero
and verifies that only the first row changes for write-one.
The 576 computed regressions use both bits, both parities, and
counts from 0 to 11. The final headers are a **re-entry boundary**:
the standalone macro has no rule for them, which is not a source
halt claim in a larger program. No fixed-table or physics theorem
follows from this file.

Reproduce from this directory with Lean 4.24.0 and Python 3:
```sh
set -o pipefail
sha256sum -c artifact.sha256
python3 check_rows.py /path/to/umc | cmp - rows.txt
lean SourceMacro.lean | cmp - receipt.txt
```
