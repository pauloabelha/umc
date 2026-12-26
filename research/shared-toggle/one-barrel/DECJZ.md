# First conditional instruction: DECJZ on one shared room per bit

The new Lean development proves this elementary fixed-wire construction in
the existing actual Wire, Steps, and OneBarrelNetwork substitution semantics.
It is the next ideal lesson, not a qualified physical S/T fixture. It does
not provide a combined INC/DECJZ register: caller-return would still be
required to share both operations.

Use one ideal shared-bit room per digit. External S enters the low digit.
For every digit, branch-old-one exits Continue. Branch-old-zero leads to S
at the next more significant digit, except at the highest digit where it
enters T of that same highest digit. Each T goes toward the low digit's T,
and the low digit's T exits Was zero. All destinations fixed. The high
digit has internal index 0 so the low digit is width-1; display labels
use the usual low-bit-zero indexing.

| Start | Actual visits (display labels) and states | Exit |
| --- | --- | --- |
| 00 | S0:01, S1:11, T1:01, T0:00 | Was zero |
| 01 | S0:00 | Continue |
| 10 | S0:11, S1:01 | Continue |
| 11 | S0:10 | Continue |

01 and 00 both finish at 00 but exit differently. It is a
test of the old value, not a test of the final value. The zero route
must restore both bits, not just take the right exterior track.

scan derives a finite actual sense path for any width: positive input
subtracts one and produces Continue; zero input flips every bit to true,
then reaches the restoration inlet. restore proves the through chain
restores all bits (including arbitrary ambient memory outside these rooms).
decjz composes the paths with 2n visits on zero and <=n visits for positive
input. barrel_decjz lifts the exact path under every admissible order and
arbitrary starting helper-return stages via Works. In particular
pair_works is the existing ideal one-barrel device theorem. No arithmetic
oracle is consulted by the wires. A terminal has no successor in Steps,
so a stated successful path is its first terminal crossing.

The independent fixed-wire replay checks all 8,190 starts at widths 1–12.
A positive input requires 1 + the count of trailing zeros; zero needs
exactly 2n. Connecting Continue by a fixed track to the low S entry yields
the finite two-bit countdown 3→2→1→0→halt in eight ideal room visits.
This feedback demonstration is independently replayed, not another
kernel theorem about a physically built machine. Removing the low T
restoration still produces Was zero but leaves 01 from start 00, a
negative control.

Resource qualification: these are shared-room visits, not individual
physical collisions, elapsed time, or a global minimum; the Lean
statement gives the positive-width bound rather than an exact
positive-input visit formula. Hardware implementation of a reusable
S/T room is still open, and this does not solve arbitrary combined
register access.

Run LEAN_PATH=../universality/.lake/build/lib/lean lean -DwarningAsError=true Decjz.lean
after compiling the existing pinned universality proof; run
python decjz_replay.py separately. Receipts included.
