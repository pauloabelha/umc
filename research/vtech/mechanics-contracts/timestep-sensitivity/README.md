# Timestep sensitivity: stable outlet, unstable transient

Thirty new uninterrupted runs on the same Rapier 0.20.0 fixture, ten
nominal releases at each new timestep, compared with the ten existing
1/960 s runs. The protocol preceded execution; no geometry, friction,
controller or solver parameter other than timestep changed. The source
includes only the previously documented read-only observers.

| Steps/s | Correct exits | First divider impulse | Initial angular velocity away from stop | Departure before / same / after board impulse |
|---:|---:|---:|---:|---:|
| 480 | 10/10 | 10/10 | 8 | 10/0/0 |
| 960 (archived) | 10/10 | 10/10 | 6 | 9/1/0 |
| 1920 | 10/10 | 10/10 | 6 | 10/0/0 |
| 3840 | 10/10 | 10/10 | 6 | 7/0/3 |

The first positive divider impulse always has a geometric moment into
the stop (all moment arms positive). The observed angular velocity at
that sample changes sign across resolutions for **all ten** releases.
The order of departure and the first positive board impulse changes for
four releases. Across the four resolutions the maximum per-release ranges
are 1.82 ms for first positive impulse, 5.99 ms for first board impulse,
23.18 ms for departure, 8.85 ms for crossing zero, and 36.46 ms for exit.
The two finest resolutions still differ in exit time by as much as 20.83 ms.

The observed outlet is consistent, but the internal switching trajectory
has not converged under this diagnostic. Do not infer a deterministic
hinge-impact response, a minimum waiting time, or readiness from these
samples. An honest next bridge contract must tolerate multiple allowed
transient paths, prove eventual readiness for all of them, and separately
qualify the contact model and real part. No new physical or Lean theorem
is claimed here.

Reproduction: use the instrumented rocker-impulse fixture, its pinned
package lock and MODEL.sha256, run sensitivity.mjs with 480, 1920, 3840,
then gzip the new receipts without metadata. verify.py independently
recomputes all milestones from the compressed raw traces and the archived
rocker-impulse receipt; it writes summary.json. Source and evidence remain
distinct from the production simulator.
