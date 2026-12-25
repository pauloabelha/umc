# L0: one powered return instead of a lift per connection

## A scoped result, not a fitted VTech assembly

The current fixed two-bit adder plan has 208 leaf components, 211 mates and
34 **modeled** M09 wheels. It was obtained by restricting a three-bit layout;
two M03/T10 stacks are now unary. Their unused inlets are not connected.
The retained arithmetic bits, boundary exits and all previously checked
layouts remain unchanged.

The new candidate graph removes **only** those two unary stateless
collector/spiral stacks (dm1 and im1) and splices their single predecessor
to their single successor. The executable source audit checks their
semantics, runs the actual placed BoundAssembly across all 16 input pairs,
runs the original and contracted functional graphs, and compares the
ordered retained-component trace, halt exit, marble identity and all
five final data states. It does not construct a replacement physical wire.
The placed execution has 3,240 leaf visits; the functional graph trace
falls from 298 to 238 visits across the input set. No hidden state reset.

## Height before routing

Let D(v) be an integer depth assigned to component v, increasing downward.
For a connection e from u to v, let c(e) be the difference in local input
and output port heights plus the desired downstream transport drop.
A powered route contributes gain g(e). The necessary height constraint is

    D(v) + g(e) >= D(u) + c(e).

It is a difference constraint, not a spatial or dynamic proof. Summing
along a closed walk cancels every depth variable. Total powered gain must
cover total requested losses. The theorem does not assume a friction law.
For the fixed, contracted graph, removing im2-t10/out -> b0/in leaves a DAG.
Assign its vertices the longest-path depths, leaving the stock-inspired
vertical M03/T10 mates at equal base depth. All other wires are unpowered.
The longest cycle gives a matching lower bound, so the height relaxation
is exact for that particular cut.

| planning transport drop per non-mate, non-return edge | original graph required return rise | reduced graph required return rise |
|---|---:|---:|
| 0 cells | 34 cells | 26 cells |
| 2 cells | 50 cells | 38 cells |

The existing estimated M09 wheel has two cells of outlet rise; the
reduced height constraints require at least 13 or 19 equivalent wheel
rises, respectively, if using only that wheel model. These are **lower
bounds on installed wheels on the common path**, not an actual achieved
piece count. The 34 installed wheels in the existing model are not
directly comparable to an unplaced lower bound. Additional losses,
supports, horizontal travel or stock connector restrictions may require
more. The zero-drop case permits flat transport and is not a physical
rolling guarantee. The two-cell planning margin is an explicit design
choice, not a measured stock parameter.

The longest reduced cycle in the two-cell model occurs during legal
arithmetic (e.g. A=1, B=2); this is not a speculative unreachable graph
cycle. Its loss is 38 integer cells. HeightBudget.lean checks the
general closed-walk potential inequality, explicit depth assignment and
matching minimal-return theorem. Source-derived weights and Lean's
14-edge list agree exactly. The output proof audit uses Lean 4.24.0,
warnings as errors and no sorry/custom axioms.

## Reproduce

From the repository root:

    node research/vtech/lab/audit-adder2-height-budget.mjs > /tmp/height-receipt.json
    lean -DwarningAsError=true research/vtech/layout-proof/HeightBudget.lean
    python research/vtech/layout-proof/verify-height-certificate.py /tmp/height-receipt.json

The audit is additive: it does not modify the existing interactive view,
physical plan, compiler, paper or main branch.

## Next physical gate

The source guides do not certify the green rocker, two-input capture
or real wheel geometry. The new insight changes the routing problem:
place the arithmetic DAG downhill; use a single supported return
assembly with individually fitted stock lifts. Remove the two
unnecessary unary collector stacks from the candidate hardware,
but do not replace their transport with teleports. The return stack
must be built from actual documented parts. Before routing, identify and
measure the rocker; qualify the collector (or actual Merge Slide, not an
invented port), and validate output capture sets against the next input
acceptance sets. If no such stock component satisfies the required
retained-state transition, the stock-only claim remains conditional,
regardless of this topological optimization.
