# RF-bit height optimization (first candidate)

The published board has 16 internal Shared Bit wheels and nine on
the interconnects. The three-edge cycle J.out→X.S, X.1→Y.L,
Y.Lexit→J.right has 0.9149948 m of net required rise, invariant
under vertical component translation. One model wheel raises
0.18 m. Consequently at least six wheel traversals are required
on that cycle under the height-only, non-reused installed wheel
model. This is not an energy-loss, time or physical fit certificate.

Using the shared `src/mechanics/height-plan.js`, the selected
candidate shifts X up .37 m, Y unchanged and the merge to −.18 m.
Interconnect wheels: 3+0+3+0 versus 2+2+5+0. Ten of the 25
lead-length screens had no nonadjacent or source-coordinate hits.
The selected candidate passed the static screen for all four
poses (one adjacent residual retained). Envelope and support
qualification remain open. Default public board is unchanged.

**Dynamic result:** five of seven attempted requests completed;
two more requested suffixes were not admitted after failure.
XY10 READ, READ, FLIP completed in one continuous world
(01/R1, 01/R1, 11/Done). XY11 READ then FLIP also completed.
XY00 and XY01 each failed on READ, escaping after the X.1
second bend. The lower bound is achieved in the candidate layout,
but neither reliability nor equivalence over all inputs is established.
Raw failures, exact events, state and readiness remain preserved.
The experimental Y and powered wheels are still not stock parts.

```sh
node research/vtech/lab/booklet/rf-height-study/height.mjs
node research/vtech/lab/booklet/rf-height-study/grid.mjs
node research/vtech/lab/booklet/rf-height-study/verify.mjs
node research/vtech/lab/booklet/rf-physics/trial.mjs '{"word":1,"requests":["READ","READ","FLIP"],"baseY":0.37,"yOffset":-0.37,"joinHeight":-0.18,"branchLead":0.49,"blindLead":0.35}'
```

The same six-wheel allocation can increase its minimum geometric
slack from about 2.2 cm to about 5.2 cm by redistributing height
(X +.40 m, Y unchanged, J at −.1475 m). This is a candidate
for further testing, not a measured kinetic safety margin.

One increased-reserve run was then executed from XY00, with branch
lead 1 m and blind lead .75 m. It reached R1 with XY11 instead of
R0 with XY00. The comparator rejected it. Changing geometry and
geometric margin alone does not identify the causal mechanism.
The raw `evidence/margin.jsonl.gz` is intentionally retained.
