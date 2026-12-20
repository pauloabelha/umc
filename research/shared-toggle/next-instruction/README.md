# Historical write-one, move-right source instruction

Minsky §14.6, printed p.272 (PDF page 20), gives the exact alternative
A→Cccc rather than A→Cc to carry a written 1 into the shifted left
counter. The other fifteen rules are unchanged. The result is not
merely a relabeling: the left counter changes by one and the trace
costs two additional tag steps. The read bit p remains independent of
the written bit.

The frozen sweep covers n,k=0…11, both read parities, and both write
variants (576 runs). It checks all three phase boundaries and the first
re-entry; the shortest observed queue has three symbols. Lean generalizes
the second and third passes from an even intermediate pair count to any
count. The write-one case instantiates that count at 2n+1.
`fullWriteOneRightEven` and `fullWriteOneRightOdd` derive all three
passes for arbitrary n,k in 5n+4k+p+8 steps. `SafeRun` requires two
symbols at each deletion. The first Lean attempt needed an arithmetic
associativity rewrite to compose the costs; this did not change the
frozen target.

With Lean 4.24.0 on PATH:
```sh
set -o pipefail
sha256sum -c frozen.sha256
python3 verify.py /path/to/umc | cmp - receipt.json
lean WriteOne.lean | cmp - receipt.lean.txt
```

The Python replay also checks the sixteen Lean productions against the
historical fixture with exactly the one specified replacement. This
does not cover a move-left, a linked multi-instruction program,
conformance with the pinned 7×4 table, source halt, or mechanical work.

`finite.sha256` retains the freeze of the initial sweep
(`verify-initial.py`), before adding the independent Lean/rule
correspondence check. Both produce the same receipt.
