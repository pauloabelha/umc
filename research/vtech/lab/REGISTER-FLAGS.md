# Flag and bidirectional-shift experiment

The 364-site cell extends the 216-site shared-register cell, retaining the exact
two 16-site RegCell internal networks with caller-return wires. Ordinary
register access, ADD, SUB, AND, OR, XOR retain their old measured costs.
New operations are CMP0/CMP1 (B < A + borrow, B unchanged), EQ0/EQ1
(equality accumulator with incoming false/true, A and B unchanged), and
SHL0/SHL1/SHR0/SHR1 (write incoming bit into B and return original B bit).
Shifts enter a real B-read caller directly. No host data copy, stale flag
reconstruction, or external dispatch between digits. Extra caller identity
contexts and distinct completion rails add 148 switches; this is not a
minimality result.

One fixed word graph wires ADD/SUB/AND/OR/XOR/CMP/EQ/SHL low-to-high and
SHR high-to-low. Public arithmetic/logic/flag/shift entry count is 15, plus
6w per-digit R/W. There are 16+8w exits including fault and external access.
The shift-in is explicitly passed as an input port; ordinary logical shift
selects zero. EQ selects true for equality, CMP selects false for B<A.

Run from the directory with the existing RegCell descriptor and existing
runtime:
  node test-register-flag-word.mjs reg.json

Tests: 20,460 exact full ideal cases widths 1–5, 14,672,088 crossings; 350
mixed width-8 native runs with actual retained state and helper schedules,
286,888 primitive crossings, 2,008,216 executed contacts with zero remaining
debt. Deliberate merged op and reversed-shift missing continuation rejected.

Lean 4.24, warnings-as-errors:
* RegisterFlagLogicData is generated with only graph routing/ready/entry data.
* RegisterFlagLogic.honesty audits all 84 cases, exact first exit, entire
  retained A/B and auxiliary state, exact actual S/L counts. native_honesty
  extends to every admissible one-barrel schedule. Standard axioms only.
* BidirectionalSeries.remap_meter, both_high_meter, both_low_meter prove
  static composition with separately fixed exit maps on both sides.
* RegisterFlagWord.word_meter and right_meter prove actual flattened
  arbitrary-width forward and backward traversals of the same graph.
* RegisterFlagWordSpec.unsigned_less and equality_flag identify the flag
  semantics; compare_preserves proves in-range B unchanged (A already
  unchanged in meter endpoint); shift_left_value and shift_right_value
  give exact arithmetic identities including transferred bits.
* RegisterFlagWordTyped.word_valid, public_flatten, public_enter check every
  port destination and typed public entry of the exact graph.
* RegisterFlagWordNative.word_native / right_native extract actual execution
  histories with full-state matching, every admissible helper schedule,
  exact aggregate executed contacts + end debt = 7*visits + start debt.
* RegisterFlagWordExport and test-register-flag-word-export compare every
  JS-supported width 1–24, complete static wires, public entries, zero ready
  and every operand unit vector: 672 rows, 4,006,160 integers, no mismatches.

External R/W is verified locally and exercised in the same full native
runtime graph, but an arbitrary-width per-digit framed-access theorem for
this new superset is not included. The CPU controller and geometry are
separate obligations. No globally minimal claim. This conditional VTech-Net
model is not a physical or stock-kit verification.
