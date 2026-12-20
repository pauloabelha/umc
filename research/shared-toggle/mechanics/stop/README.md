# Is a hard stop necessary for the isolated rocker to recross?

Only the joint limit differs. Each cell reports four reflected, centered
0.75 m/s trials on the same already-selected-throat model.

| Step frequency | With ±0.30 rad limit | No limit |
| --- | ---: | ---: |
| 960 Hz | 4/4 pass; 1 crossing | 0/4 pass; 3 crossings |
| 1920 Hz | 0/4 pass; 2 crossings | 0/4 pass; 3 crossings |
| 3840 Hz | 4/4 pass; 1 crossing | 0/4 pass; 2 crossings |

The recross phenotype can occur without the hard limit; removing the limit
is not a rescue. This does not establish identical causal mechanisms in both
arms. Removing the stop changes the cam trajectory and contact as well as
the excursion. The limited result is not consistent under refinement; do not
use either fine rate alone to certify the model. The no-limit arm is a
diagnostic only, not a manufacturable proposed design.

Run from UMC repository root, with installed package-lock dependencies:
`node path/to/stop-trace.mjs` and
`ROCKER_REMOVE_STOP=1 node path/to/stop-trace.mjs`. The gzip receipts
contain complete step trajectories.

The repository stores every trial's summary and a SHA-256 of each complete
trajectory export in `trial-summary.json`; the commands above regenerate
the raw traces. Both regenerated exports were byte-identical to the archived
gzip receipts during integration.
