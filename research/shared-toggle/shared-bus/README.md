# Shared ideal read/flip bus and a two-control Minsky slice

The same physically represented symbol serves both q2 and q3.
No per-control clone of a full symbol is present. The bus does create
synchronized *physical* copies inside each bit, which count in the cost.
There are two independent high-bit reads on the same high-bit bus and
four low-bit reads (state × high result) on the same low-bit bus.
All writes go through those same payload bits.

## Builder

For n >= 1, k >= 0, make n read/flip groups storing the same logical
bit. Each group uses a Fig. 15 pair and enough Fig. 12 edge duplicators
to provide one toggle switch and m = (n−1) + 2n + k blind lines:

- for read j, visit every group except j through its unique line for reader j;
  those groups flip, and j is still at the old bit;
- traverse group j's switch, selecting its old-0 or old-1 exit while
  flipping group j too;
- that exit goes through one of two read-j restore paths, each traversing
  all n groups once on dedicated lines. Every group is now back at the
  old bit; caller and old-symbol identity survive in the fixed exit;
- each independent flip command uses its own series path through all
  n groups and reaches its single designated exit, with the complement
  retained by all groups.

Every Fig. 12 private auxiliary starts solid and returns solid at
its local exit. There is no reset in the simulation. Old bit/caller
identity are conveyed by wiring rather than runtime evaluation of the
table. This is Fig. 13-style series replication with explicit binary
restore paths, not a claimed optimized k-state setter or all of
Theorem 2.9. Each group here costs 2m original primitives; total 2nm
per bus. For the two-control slice H=(n=2,k=1) is 24 primitives,
L=(n=4,k=4) is 120, making 144 primitives plus 432 fixed wires.

## Pinned q2/q3 cases

| Input | 0=00 | y=01 | 1=10 | A=11 |
|---|---|---|---|---|
| q2 | write y,R2 | write 0,L1 | write A,R2 | write y,R6 |
| q3 | Halt, unchanged | unchanged,L3 | write A,L3 | write 1,L4 |
| q2 primitive counts | 220 | 220 | 236 | 192 |
| q3 primitive counts | 168 | 168 | 240 | 240 |

Read high by the entry's own port, then read low by the entry/high pair.
The selected low output is hard-wired into the appropriate high- or
low-flip line, or directly to its fixed public exit.
A q3/0 halt stops the input word; this test does not inject another
marble after halt.

Run python3 bus.py > rerun.json and compare to receipts.json.
72 bus calls exercise five (n,k) sizes, both initial values, both
instruction orders, and all auxiliary bits after each call. The
slice ran all 8 table rows and 55 completed or terminal calls in
total with several interleaved q2/q3 words and no reset inside a
word. Both cut inlet cases failed. Full routing cases and 00 wiring
are in receipts.json. The vendored kernel also ran the prior q2-only
16-call trace byte-identically.

**Cost matters:** the original optimized q2-only candidate needs 34
primitives; structural addressability of only two controls already
costs 144 in this simple construction. This is a constructive upper
bound, not a lower bound. High/low alternatives or the paper's
threshold-chain/setter family might reduce practical cost. No Lean
verification for this new graph, no seven-inlet interpreter, and
no mechanical layout or reusable physical part claim.

The committed raw receipt is losslessly compressed:
`python3 bus.py | cmp - <(gzip -dc receipts.json.gz)` (Bash).
