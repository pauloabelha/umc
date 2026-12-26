# Reg(w): verified bit-addressed register (Gate 1 partial)

## Physical carriers in the ideal S/L model

The single-bit component has sixteen S/L leaf switches. Its three
synchronized two-switch data pairs are R (sites 0,1), W0 (8,9), W1
(12,13). At a ready boundary all six carry the same Boolean value. The
other ten leaves are temporary caller-specific return-routing pairs
(sites 2–7,10–11,14–15) with ready value one.

The explicit wire table in RegisterCell.lean is the authority. It is also
generated independently using the exact existing pair/duplicate reader
builder and compared wire-for-wire before native replay. No operation
uses the bit decoder to select a transition; a control marble crosses
each local S/L switch, flips its bit, and follows the fixed outgoing
rail selected by its old bit or the L-line exit.

Each cell has three external entrances and four distinct outputs:

| Operation | Input (raw cursor) | Output | Old→new | S calls | L calls | Total calls | Charged contacts |
|---|---:|---|---|---:|---:|---:|---:|
| READ | 3 | R0 (0) or R1 (1) | b→b | 6 | 6 | 12 | 84 |
| W0 | 19 | W0done (2) | 0→0 | 4 | 4 | 8 | 56 |
| W0 | 19 | W0done (2) | 1→0 | 9 | 9 | 18 | 126 |
| W1 | 27 | W1done (3) | 0→1 | 9 | 9 | 18 | 126 |
| W1 | 27 | W1done (3) | 1→1 | 4 | 4 | 8 | 56 |

Read uses the destructive sense in R and restores through the returned
old-bit-specific blind path. A write of the existing value restores the
selected writer pair. A changed write already has the correct value in
the writer pair, and physically toggles R and the other writer pair.
All auxiliary pairs are restored, and all three data pairs agree again.
R0 and R1 are different physical rail destinations, not a hidden host read.

The S/L calls are exact. Native room contact charges are 2 per S and 12
per L. The actual number of contacts is schedule dependent, and
contacts + end debt = charged contacts + start debt. Pending helper stages
are retained across calls; the ready bank does not mean all helpers have
returned to the barrel. All physical feasibility remains conditional on
the abstract one-barrel model, not a stock-fit or real hardware claim.
The 16 S/L sites correspond conditionally to 16 rooms or 112 seven-site
room positions, excluding tracks, lifts and support.

## Parameterization and scope

Reg(w), w > 0, is a disjoint bank of w exact reusable cells. Bit k's
primitive leaves are 16k…16k+15, with public operation entry 3k+op and
exit 4k+localExit. There are 16w switches, 3w public operation entrances,
4w exits. The constructive typed import gives a balanced hierarchical
ownership tree and a static interconnection boundary adapter. This
import's generic tree may not preserve the original grouping in cell
blocks for arbitrary widths; the proof identifies all contiguous frame
blocks directly. It does not claim a compact stock-layout router.

The Spec maps (selected bit, operation, old ready bank) to new logical
bit, output and cost. All other data and auxiliary latches are proved
unchanged. This is an exact bit-addressed bank, not a whole-word
single-entry register transaction or ready-bank instruction controller.
A whole-word operation, real caller routing to arbitrary addressed bits,
or integration with a different ALU encoding must still be implemented
by explicit components and a separate refinement proof. The external
relaunch in these tests is an operation of the interface, not a
mechanical self-powered return-loop claim.

## Proofs

- RegisterCell.flatten_exact, enter_exact, count_exact: typed blueprint,
  actual 16-site S/L netlist and public entries.
- RegisterCell.honesty: all six semantic cases proved by kernel checking
  the actual trace, with positive genuine first exit and distinct S/L
  counts/exact charges.
- RegisterCell.two_calls: literal retained-state result from first call
  serves as the initial retained state of the second; only control entry
  moved externally.
- RegisterCell.native_honesty: arbitrary matching retained native state
  and every admissible helper schedule, actual native run, debt law.
- RegisterBank.event_lift, replay_lift, first_lift: arbitrary literal
  local event/traversal lifts to any selected cell inside any prefix and
  suffix of ready cells.
- RegisterBank.bank_honesty: exact complete-bank ready/frame result,
  same local costs for arbitrary widths regardless of bit address.
- RegisterBlueprint bank_admissible, bank_flatten, bank_enter,
  bankBlueprint_count, bank_blueprint_honesty, bank_native_honesty:
  all properties on the actual typed Reg(w) blueprint and arbitrary
  schedules, without adding a hidden state or transition.
- RegisterExamples checks missing read wire, a 3-bit write preserving
  other cells, incorrect frame rejection and write→read using the
  actual resulting full physical state.

All modules compile on Lean 4.24.0 with warningAsError. Axiom audits
use only standard propext/Classical.choice/Quot.sound.

## Reproduction

From prior-art (with the Gate 0 native VTech lab on its pinned branch):
```sh
lake env lean -DwarningAsError=true --run ExportRegister.lean > /tmp/register-cell.json
cmp register-cell.json /tmp/register-cell.json
node test-register-native.mjs ../research/vtech/lab /tmp/register-cell.json
lake build
```

The script executes all initial words, addresses and read/write
operations at widths 1,2,4,8 under ten scheduling variations (some
start with specified legal nonzero helper-debt stages) and persistent
128-call sequences at widths 1,8,32 under ten schedules, no
between-call bit/helper reset. It uses the exact existing native room
transition procedures; compares every exit and retained bit against
the literal S/L trace; checks complete ready state, S/L counts,
native contact-debt law and rejects a severed read route.

Results: 67,500 accepted operations, 855,028 literal S/L visits,
6,871,381 actual modeled native contacts and 5,985,196 charged contacts;
summed per-call initial debt 4,285,113, final debt 3,398,928, so both
sides of the aggregate conservation identity equal 10,270,309. Raw
contacts exceed charges because many cases explicitly initialize nonzero
helper debts; persistent sequences retain those stages instead of
reinitializing.
all positive cases passed and the deliberately broken wire failed.
These are abstract discrete-event simulations, not continuous physics.

This is a Gate 1.1/1.2 register sub-result only. It does not establish
ALU, RAM, full CPU, whole-word interface, stock-kit practicality, or
complete Gate 1.
