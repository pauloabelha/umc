# Historical write-right: arbitrary-counter parity separation

`fullSecondEven` and `fullSecondOdd` check the literal source phase from
`C c^(4n+1) S s^m`. For `m = 2k+1`, the result is
`D1 D0 (d1 d0)^(2n) T1 T0 (t1 t0)^k`; for `m = 2k`, the
result differs only by removal of leading `D1`. Each pass takes
`2n+k+2` tag steps. For `k=0` in the even case, S deletes D1 itself.
For positive even counts a final s deletes D1. In the odd case neither does.

`firstThenSecondEven` and `firstThenSecondOdd` derive both passes as one
source trace and check exact word-level correspondence at the seam.
SafeRun requires two symbols before every actual deletion; `secondOutput`
bounds the even result by three, and the odd result has one more symbol.
Phase2 extends the earlier standalone first-pass proof with only the four
new productions and their supporting symbols, and rechecks that proof.

With Lean 4.24.0 on PATH:

```sh
sha256sum -c frozen.sha256
lean Phase2.lean | cmp - receipt.txt
```

No simulated table, wire graph, final selection pass, source halt or hardware
proof here. The historical fixture's measured traces remain separate.
