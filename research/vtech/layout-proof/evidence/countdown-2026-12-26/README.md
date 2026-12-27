# A countdown that stops only when it sees old zero

L2 ideal shared switches, L1 conditional VTech-Net. This literal
four-switch derived circuit uses the previously checked guarded DECJZ
construction, but joins both Normal outlets back to its DECJZ inlet
(B.Branch). The Zero outlet remains terminal. No extra switches, external
relaunch, or observer-controlled decision. It is a new fixed circuit,
not a claim that the original two-entry register has the same interface.

| Source | Destination |
| --- | --- |
| B.Blind | B.Branch (return) |
| D.Blind | B.Branch (return) |
| A.Blind | Zero (unchanged) |

The wire table is [4,2,-3,5,6,2,7,0,6,1,4,2]. One marble starts at port
2. Read physical poses A high data bit, B low data bit, C and D temporary
poses initialized zero. The following complete call boundaries are derived
by literal local transitions, not by the reference counter.

| Initial number | Completed return visits (value) | Final Zero visit |
| --- | --- | --- |
| 0 | none | 8 |
| 1 | 5 (0) | 13 |
| 2 | 6 (1), 11 (0) | 19 |
| 3 | 5 (2), 11 (1), 16 (0) | 24 |

Start at one: after five switch visits, every pose is zero. Nevertheless
the marble returns to B.Branch. Eight visits later the poses are again
all zero but the marble stops. The distinction is not the number stored,
it is which continuation the traversal selected. This is an immediate
concrete use of the merge/continuation idea in the booklet.

## Break one connection

Direct A.Blind to B.Branch as well. Positive decrements are still correct,
until the machine reaches zero. At zero the entire ideal configuration
(data, auxiliary poses AND current inlet) recurs every eight crossings.
The arithmetic can look correct forever, yet the program cannot halt.

Lean theorem `Countdown.exact_countdown` proves exact first-exit costs and
final all-zero state. `broken_reaches_cycle` gives the finite prefix for
each initial value. `broken_never_exits` proves no terminal is ever
reached at any finite step in the broken graph, by induction on the
eight-step recurrence and terminal absorption. Standard axioms only;
no sorry, custom axioms or native_decide. This is an exact finite-state
theorem, not a statement about an unbounded counter.

The pinned native engine was independently replayed for all four values
and 102 scheduler policies. Good: 408 runs, 6,528 crossings, 30,977
executed contacts + 439 final debt. Broken: 408 runs, 9,792 crossings,
45,648 contacts + 456 debt; verifies two cycles after the zero prefix.
Every crossing compares total ideal/native retained state and output;
the native contact accounting stays balanced. These are conditional
discrete model checks; the Lean nontermination theorem concerns the
ideal machine, not measured physical motion or stock geometry.

Reproduce:
```sh
lean -DwarningAsError=true Countdown.lean
node verify.mjs
sha256sum -c SHA256SUMS
```
