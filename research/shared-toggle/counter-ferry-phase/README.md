# Four free-running ferries, a finite phase challenge

The question was whether the four modeled wheels had only worked because they
started in the same pose. The original one-shot marble launch and exact B
geometry are unaffected by changing a wheel's **initial** phase. The experiment
is pinned to the sustained fixture of local `f96d4e18` / remote `b5a0c60`
(tree `490e0f91c8f6c7a58697d41047f4bf8ca79e9fe2`); the B constructor and
sustained observer are also checked by source digest at launch. The scaffold is
the same experimental **fixed** shell, not four detachable tested hardware
couplers.

**Result.** All **6/6 shifted-phase intact runs** (three vectors × starts
00 and 11, at 960 Hz) completed eight physical increments and seven
direction-bracketed reentries with the same original marble. All 48 output
words and their 250 ms holds were independently checked; both zero-offset
trials are byte-identical to their earlier sustained receipts. The two matched
staggered floor cuts completed the initial increment and reached all four
powered crests and the east waypoint, then fell at the missing floor
(19.7146 s from 00, 24.7010 s from 11), without crossing the reader again.

| Initial wheel ages | Eighth output from 00 (s) | Eighth output from 11 (s) |
|---|---:|---:|
| Zero reference | 179.456 | 178.049 |
| Common half pocket | 179.999 | 179.541 |
| Stagger by tier | 175.811 | 176.164 |
| Reverse the stagger | 184.394 | 183.947 |

Across the 42 reentries under changed phases, center offsets at the original
reader were +7.580…+7.648 mm lateral, +11.351…+11.984 mm vertical and
0.770…0.886 m/s forward. Phase moved observable timing, but this tiny, symmetric
phase challenge did not furnish a mechanical failure. This does **not**
establish reliable behavior at arbitrary independent phases, release offsets,
friction, motor speeds, or machining fit; neither does it qualify 1920 Hz under
shifted phase or either of the two other initial bit words. Timing varies by
up to ~9 seconds end-to-end, and eight increments take nearly three minutes at
this geometry. No hardware, portability, or universality claim.

The read-only drive audit checks all ten virtual-age vectors by confirming exact
equality of unaltered descriptors and equivalent phase advance at 200 sampled
drive poses; max quaternion representation delta was 5.31×10⁻¹⁵. Both initial
rotor **body** and base **drive** quaternion advance together, so there is no
startup one-tick phase jump and no event synchronized motors.

## Replay

From this artifact directory, using Rapier 0.20.0 and Node 24.24.0:

```sh
sha256sum -c frozen.sha256
(cd receipt && sha256sum -c receipt.sha256)
node audit-drive.mjs | cmp drive-audit.json -
node summarize.mjs receipt gz | cmp summary.json -
for row in 2 9; do
  node launch.mjs ../../.. "$row" > "/tmp/umc-phase-$row.json"
  gzip -dc "receipt/$row.json.gz" | cmp - "/tmp/umc-phase-$row.json"
done
```

Rows 0–9 are the frozen [matrix](cases.json); use any index with the replay
command. [Summary](summary.json) contains all chronology and hinge checks.
This adds no production or Lean code.

Both predeclared fresh replays, row 2 (00 stagger intact) and row 9
(11 stagger with floor cut), were byte-identical to the original receipts.
