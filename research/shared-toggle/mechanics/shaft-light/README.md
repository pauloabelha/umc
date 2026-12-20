# Positive-density lighter shaft: releases return, fixed-time gate still fails

Keep the exact exposed collision shapes. Lower the actual mass density
of the far vane to a positive effective 100 kg/m³, rod to 150 kg/m³.
This is a rigid-body lightfill/shell proxy, **not** hardware evidence
for strength or a match of the true hollow section's inertia tensor.
No inertia setter or extra torque was used. The prior analytical plate
contribution estimate had a factor-of-ten arithmetic error, corrected
in PLAN, and is not a bound on the assembled engine moment. Measured
pivot-axis moment is 3.306e−5 kg·m², down 15.4% from 3.906e−5 kg·m²;
it did not match the split 2.626e−5 kg·m².

Frozen held-out grid: two initial states, writer offsets −1/0/+1 mm,
1440 and 2880 Hz and a 3840 Hz anchor. 18 cases per arm, 72 total.

| Arm | Release | Full settled unloaded read |
|---|---:|---:|
| Lighter, active extractor | 10/18 | 0/18 |
| Original, active extractor | 0/18 | 0/18 |
| Lighter, sensor extractor | 0/18 | 0/18 |
| Original, sensor extractor | 0/18 | 0/18 |

All far catches encoded the complement and there were no extractor vs
rocker solver contacts. Of the lighter active cases, five met the
release-time gate. But all ten releases left the arm moving at
0.123–0.314 rad/s when the independent far ball arrived at fixed
1.2 seconds, versus the allowed <0.10 rad/s. The eight retained cases
met the usual read/settle check *while loaded*. These two properties
do not combine into a qualifying run. Do not slide the read time,
and don't claim a reusable operation.

`UMC_REPO=/path/to/umc node light.mjs > rerun.json` reproduces the grid.

### Offline settling diagnostic (no acceptance change)

Replay adds per-step angle, angular speed and writer-contact logging for
the 18 active lightweight cases; the summary script verifies that all
original result fields match before processing. It finds the start of the
terminal contiguous interval with correct angle magnitude >.60 rad,
absolute angular speed <.10 rad/s, and no writer contact. All ten release
cases have such an interval beginning 1.527–1.809 s after launch,
0.412–0.778 s after the passive exit, with at least 0.25 s before the
2.2 s cutoff. Eight remain captive at cutoff. The original far read
was still executed at 1.2 s in every replay. This is a timing diagnostic,
not a successful read with a new threshold or altered schedule.

If a future build routes the exiting ball itself into a stop-and-release
or path dwell, a straight timing track requires a defensible maximum
speed; for illustration only, at 0.55 m/s, 1.03 s minimum transit means
at least 0.57 m of path. The 1.03 s combines the largest observed wait
with a 0.25 s guard and is not a certified tolerance. A folded path,
passive clocked escapement, or physical unloaded-state interlock would
need independent tests; a timed path does not resolve the trapped 8/18.
No timed mechanism was built or evaluated here.

`UMC_REPO=/path/to/umc node settling.mjs | gzip -n > settling-traces.json.gz`
then `node settle-summary.mjs > settling-summary.json`.

The complete expanded trace is regenerable by the exact commands above;
its uncompressed SHA-256 is recorded in `settling-traces.sha256`.
The committed `runs.json` preserves all trial outcomes.
