# M18 → M56 timing experiment: exact boundary admission

Scope: synthetic, fixed laboratory M56 inlet after pickup, not a connected VTech route.
Neither force nor geometry changed. M18 outlet timing and material order were retained
from the same 80 successful pair records. Momentum and lateral position were NOT
transferred; these remain fixed synthetic input conditions.

The original seam test checked overlap at the requested pose, then called the
standard drop function at a different pose, then moved the ball to the requested
pose before the first physics step. Six secondary refusals were therefore
artifacts of the old guard. Replace this with atomic boundary injection:
create a body at the requested position, velocity and spin, with admission
checking that actual position against existing balls. No movement/repositioning
of existing balls, no gap extension and no state reset within a pair.

| Test | Original | Atomic injection |
|---|---:|---:|
| Matched solo pairs | 80/80 | 80/80 |
| Complete paired requests | 64/80 | 70/80 |
| Admitted and routed correctly | 144/160 | 150/160 |
| Actual inlet occupied | 10 | 10 |
| Incorrect secondary guard refusal | 6 | 0 |
| Gap ≤ 50 ms | 0/13 | 3/13 |
| Gap ≤ 100 ms | 32/48 | 38/48 |

All 80 solo records and 74 pair records are identical, including observations.
Each of six changes adds one successful admission; no previous pass regressed.
All 150 admitted balls reach their correct observed aperture once.
The ten actual collision-risk requests remain rejected rather than hidden or
delayed. The boundary admission test checks pose, velocity, spin, occupied
refusal and invalid input. This is an API-accounting correction, not a
mechanical improvement, and does not certify wall clearance or stock parts.

Reproduce: node research/vtech/lab/m56/test-boundary-admission.mjs
and node research/vtech/lab/m56/test-barrel-gap-atomic.mjs.
Raw receipts: booklet/receipts/umc-m56-barrel-gap{,-atomic}.jsonl.
Next: test the observed barrel outlet lateral offsets only as synthetic
boundary variations. Real receiver geometry, guaranteed outlet-to-inlet
position/velocity transformation and occupancy handling remain missing.
