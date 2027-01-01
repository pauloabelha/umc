# RF-bit: retained-state mixed operations

Pinned source: main commit 94ba43fdde8a0a3b134b8ec0fe818d267aedf308,
tree 25946029fb0ac7fb685034852d314767d0eb0c6e. Node v24.24.0,
Rapier 0.20.0. This is the connected 126-part experimental RF
board, still including non-stock merge/return guides and wheels.
No stock qualification or claim about real T16 is made.

The two order witnesses start at XY=00 and have the same multiset
of public requests: two READs and one FLIP. Each sequence runs in
one world, with only one initial admission of each resident helper.
The last nominal test starts at XY=11. Each request is admitted only
after the previous reaches readiness. All transitions are integrated,
with no mid-sequence reset or semantic steering.

The independent observer checks actual outlet, pose, helper residence,
mechanism settling and all ordered child/transport crossings.
The archived receipts are the original trial rows, including failures
and any aborted suffix. The standalone checker replays the observations
against the installed circuit and semantic core, checks clock continuity,
request identity and retained state, and counts output multiplicities.
It constructs separate boards to check records; that is not another
physical replay. These are nominal model runs, not estimates of failure
probabilities or an exhaustive timing certificate.

Reproduce from the pinned checkout:
```sh
cd /path/to/pinned/umc
npm ci
node research/vtech/lab/booklet/rf-physics/trial.mjs '{"word":0,"requests":["READ","FLIP","READ"]}'
node research/vtech/lab/booklet/rf-physics/trial.mjs '{"word":0,"requests":["FLIP","READ","READ"]}'
node research/vtech/lab/booklet/rf-physics/trial.mjs '{"word":3,"requests":["READ","FLIP","READ","FLIP"]}'
node /path/to/evidence/check.mjs "$PWD"
```

## Result

All ten requests completed with the independently observed ready
boundary, across three continuous worlds. In the first two, XY=00
is the same initial state, XY=01 the same final state, and the same
two READ and one FLIP requests were made. Their different output
multiplicities distinguish the histories, not merely the order of
the output list:

| Request order | R0 | R1 | Done | Final XY |
| --- | ---: | ---: | ---: | --- |
| READ, FLIP, READ | 1 | 1 | 1 | 01 |
| FLIP, READ, READ | 0 | 2 | 1 | 01 |

This realizes a nonabelian witness in the **candidate physical model**
without concurrent external inputs. It is consistent with the abstract
RF semantics. The third world from 11 returned to 11 after four
requests, with outputs R0, Done, R1, Done. No repeated exact nominal
campaign establishes the stock mechanics; varied admissible entries,
phase, tolerances and measured T16 remain outstanding.
