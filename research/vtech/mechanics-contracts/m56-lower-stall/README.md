# Lower receiver: isolated stall and timestep sensitivity (2026-12-27)

**Goal (L0.5):** localize the two previously observed ordinary-marble
antecedent failures, without retuning geometry or magnetism. This is a
diagnostic of the inferred model, not a stock T17 geometry certificate.

## Frozen source and protocol

Use the archived grid/stress evidence at main commit
[071bb31](https://github.com/pauloabelha/umc/tree/071bb31c172e94847973e5e654b30cf33bdf3ce4/research/vtech/lab/m56).
The archive is `evidence.zip`, SHA-256
`9d3731da787f455238b9aa56f614c9c9ad35b8a65e982556698d50a7e2b4c876`.
The eight archived isolated ordinary inputs in `basin-antecedent.jsonl`
include both failures and six controls. Use the unchanged center config
in `basin-protocol.json`. Reproduce at 960 Hz, then compare 480 and
1920 Hz, with four seconds of solver time for each input.
No trajectory changes or resets after launch. The frozen lab's internal
clock continues to use its original step size; the new observer uses
actual solver time and does not use internal timestamps or classifier
flags. For these ordinary marbles, none of the internal bookkeeping
affects the dynamics. Require exactly one near-aperture crossing, using
the same interpolated aperture rule as the preceding ordinary tests.
Record positive normal impulses by collider, poses and velocities every
25 ms. The cases are intentionally selected failure reproductions,
not independent reliability samples.

## Results

| Solver frequency | Correct near crossing | Previously stalled inputs |
|---|---:|---:|
| 480 Hz | 8/8 | 2/2 |
| 960 Hz | 6/8 | 0/2 |
| 1920 Hz | 8/8 | 2/2 |

All eight 960 Hz classifications match the archived baseline.
Both failed inputs settle near the first bend at approximately
x = -0.572, y = 1.865 cells, with zero linear and angular velocity.
The same three wall colliders carry positive normal impulses during
each of the last 961 steps (t >= 3 s):

- T-17 curved catch/wall1/-1 (first positive impulse at 67.7–69.8 ms)
- T-17 curved catch/wall1/1 (86.5–89.6 ms)
- T-17 curved catch/wall0/-1 (117.7–121.9 ms)

There is no floor contact with positive impulse in either stalled run.
This is a wall-supported contact configuration, not magnetic capture.
The fact that both coarser and finer steps eliminate the stalls
**does not demonstrate convergence**. It shows numerical sensitivity
at an inferred segmented-wall corner. The correct remedy is to recover
the stock track's continuous molded shape and test temporal convergence
and entry conditions; choosing the timestep with the best rate
would hide evidence. A ball leaving the near aperture falls outside the
fixture in this unbounded simulation; its later coordinates are not
evidence of a complete downstream track.

## Reproduce

Node v24.24.0, @dimforge/rapier3d-compat 0.20.0. Extract the frozen
archive, put `lower-stall-audit.mjs` beside its `physics.mjs`, and
install the pinned dependency. From that directory:

```sh
node lower-stall-audit.mjs > observed.jsonl
gzip -dc observations.jsonl.gz > expected.jsonl
cmp expected.jsonl observed.jsonl
```

Two local executions produced byte-identical observations.
The result archive contains all 24 runs, including failed results,
not just the summaries. No Lean or upper-stack claims are changed.
