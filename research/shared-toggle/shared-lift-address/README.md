# What must survive the climb?

An ordinary elevator with one return outlet cannot replace all six
connections of the staged three-lever relay. **Even if a selector in
the loft can read all three retained bits without changing them, it
needs at least three distinct arriving lanes or labels.** At retained
state XYZ=101 the ball can be bound for:

- ZA, after X.Common on Through from zero;
- XB, after Y.Short on Through from one;
- YA, after Z.Common on Switch from zero.

All three events occurred in the staged collision traces. Once their
paths are fully merged and no trace of the origin remains, the bits
cannot tell the selector where to go. This is a three-way collision
of information, not a timing race.

The bound is tight in this address model. Make one lane per *source
station*, not per output. X always sends to ZA. Y needs only the retained
Y bit (1→ZB, 0→XB); Z needs only the Z bit (1→YA, 0→YB).
The three binary patterns above also explain why two lanes fail even
with arbitrary access to the lever bits. A fixed-return elevator with
no bit observations needs five distinct routes, not six: X.Common
and X.Long can already merge because both were wired to ZA.

The netlist walk covers both calls from both valid boundaries and agrees
with all 704 relevant staged handoffs (11 event classes × 64). That
fixture repositions the ball externally. No physical merging, sensing,
routing, or lifting is demonstrated. Three channels might share one
motor, which would share power without erasing their route identities;
a single merged channel would need another physical state carrier.
Neither a stock solution nor a lower bound on different relay
architectures follows.

Replay with `set -o pipefail; bash replay.sh /path/to/checkout | cmp receipt.json -`
against the pinned 150-mm fixture and its local dependencies.
