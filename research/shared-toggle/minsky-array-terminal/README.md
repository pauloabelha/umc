# Protected terminal output through the static ideal array

A stronger integration test than halting alone: use the smallest prior
protected terminal case, which should output logical symbol C. Build
one finite array of identical compiled Minsky 7×4 cells; initialize
the finite program and word with zero elsewhere. Each output's
direction/state combination is flattened into its neighbor's fixed
connector before execution. No oracle chooses a simulator address.

Before starting the leaf run, plan.py ran the separate reference
only to choose an address interval. It observed 0 through 252;
the fixed plan gives [-8,260] (269 cells). Compute budget is 55M
original primitive visits and 300 CPU seconds. The experiment uses
the saved plan, not the plan generator. It will not retry after a
budget stop. It records the agreed prefix on a leaf-cap error.

| Result | Observed |
|---|---:|
| Source moves | 38,074 |
| Verified observation boundaries (including halt) | 38,075 |
| Actual original primitive visits | 38,356,036 |
| Terminal | address 210, q3 reading 0 |
| Ideal primitive sites | 448,154 |
| Fixed connections | 1,344,462 |
| Measured array CPU time | 7.772 s |
| Peak process RSS | 33,664 KiB |
| Decoded terminal output | C |

The observer verifies the executed next state and direction and all
primitive bits of the changed locality at every boundary. A final
whole-array comparison checks all states. The projected tape equals
an independently run source reference, and the previously checked
bounded decoder is now applied to that **actual array tape**. It
recovers C, matching the independent terminal 2-tag interpreter's
paired representation PAD,C,C. The observer and decoder do not
modify a leaf move, tape state or route. The trace digest is over
all boundary receipts, not the entire raw leaf sequence.

Run python3 terminal_array.py > rerun.json to reproduce result.json.
runtime.log records first integration's separate process measurement.
This integrates one protected tag example end to end; it is not
general source compilation/output decoding, Lean-proved universality,
or verification of the mechanisms in a children's kit. Costs still
exclude physical supports, routing geometry, lift and energy.
