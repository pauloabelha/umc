# Historical write-zero, move-right: full source-level transformation

Lean 4.24 checks the literal third (selection) pass for arbitrary n,k and
both parities. Its two source words are the exact outputs of the second
pass. In the even branch the D0 rule produces a leading a0 which the last
right-block operation consumes, restoring the A0 header. This includes
the zero-size case, in which T0 itself consumes the leading a0. The odd
branch sweeps without that extra symbol.

The exact 2n+k+2 third-pass count is proved by fullThirdEven and
fullThirdOdd. The composed fullWriteRightEven/Odd theorem derives
A_p a_p^(4n+1) B_p b_p^(2k+1) in 5n+4k+p+6 steps, with at least two
symbols before every deletion by SafeRun. This is one source instruction,
not the mirrored/other instruction families, a full compiler, the pinned
7×4 table correspondence, a halting theorem, or a result about physics.

Reproduce with Lean 4.24.0 on PATH:
```sh
sha256sum -c frozen.sha256
lean Phase3.lean | cmp - receipt.txt
```
