# M-18 candidate: observed pair contract (2027-01-01)

Source: main `f53fc4e990375e3c4568c26be89e7206e9ac6df4`,
`research/vtech/lab/booklet/m18/dynamics.mjs`, blob
`2551c7f7237feb0aa7b56a1190d9a840c1f9b627`. The local copy adds
only a read-only velocity/spin/orientation observer for retained balls and adjusts the import path.
The candidate uses broadMouthSettings, unmeasured tray and receiver;
no stock qualification. For replay, overlay this evidence directory at the same path in a checkout of the pinned main commit, install its dependencies, then run from this directory:
```sh
node campaign.mjs > /tmp/m18-replay.jsonl
node summarize.mjs /tmp/m18-replay.jsonl
```

One inlet, one outlet, retained first marble. Independently initialize
each four-pair world; do not reset the tray between pairs. Use B=ordinary,
C=metal, 2/4 g model masses. The first free drop must be retained and
the tray settled at the second admission. Each of the two correct
receiver exits must be observed with the existing outlet/contact
predicate; record their position, velocity, spin and crossing time.
Declare sampled readiness after 0.1 s of consecutive settled tray
samples following both exits, and check again after 3 s. Remove only
observed correctly exited balls. No control of trajectory. Stop a
world at its first failure. Exit/contact predicates are model observers,
not independently validated contact geometry.

The development worlds use offsets ±0.025 cells and gaps 1.375/2 s.
Holdout worlds use zero offset or the intermediate 1.625 s gap.
Each order BC and CB tests 16 development and 20 held-out pairs.
All 72 mixed pairs pass. A joint output box over all 10 position,
velocity, angular-velocity and relative time coordinates per ball,
fit on development only and indexed by arrival order and ball type,
covers both outputs on only 2/20 BC and 2/20 CB held-out pairs.
Ready-time intervals cover 19/20 and 14/20, respectively. These
are empirical envelopes, not rigorous bounds or hardware measurements.
The ready lag in the held-out examples is the imposed dwell,
not an independent mechanical settling constant.

Same-type probes cannot be generalized from the mixed results:
BB retains the first but produces zero correct exits on the first pair;
CC completes all four requested pairs. The model therefore does not
satisfy an unconditional, type-independent two-marble barrel contract.
Do not generalize coverage to arbitrary incoming energy, timing,
or a mounted seam. Admission starts at rest above the tray, not at
an upstream physical connector.
