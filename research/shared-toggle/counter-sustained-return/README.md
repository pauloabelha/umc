# Sustained closure of the two-bit counter

First sealed checkpoint: from 00 at 960 Hz, the original marble produced
01→10→11→00→01→10→11→00, through seven real reader reentries after the one
time-zero release. Eighth common-output event: 179.45625 s. All eight words
held at least 250 ms (no contrary hinge sample within any of those holds).
At both rates the matching return-floor cut starting at 00 reached the
fourth crest and the east waypoint, fell in the unsupported grade and made
no return. The bounded checkpoint establishes nominal sustained closure at
960 Hz, not tolerance or a verified physical kit.

Nothing alters B's geometry, motor phases, or release. The launch file
pins B's complete source hash and copies its existing setup without edits.
The new qualifier only counts direction-bracketed actual aperture visits,
decodes retained bits from hinge orientations, and stops after the eighth
validated hold or first failure. See [PROTOCOL](PROTOCOL.md). To reproduce the
checkpoint branch from this directory:

```sh
sha256sum -c frozen.sha256
node launch.mjs ../../.. 0 960 intact > /tmp/umc-00-960-intact.json
gzip -dc checkpoint-00/0-960-intact.json.gz | cmp - /tmp/umc-00-960-intact.json
node launch.mjs ../../.. 0 960 return-cut > /tmp/umc-00-960-cut.json
gzip -dc checkpoint-00/0-960-return-cut.json.gz | cmp - /tmp/umc-00-960-cut.json
```

## Full locked matrix

The second checkpoint covers all four initial words at both 960 and 1920 Hz.
**8/8 intact** cases produced eight collector completions and seven qualified
reentries each: 64 correct completion words, 56 qualified reentries, and no
contrary signed hinge transition within any 250 ms completion hold. Eighth
outputs came at 177.073–180.049 simulated seconds. The complete return cycles
between outputs took 22.999–28.740 s. Reentry center positions were
+7.601…+7.649 mm lateral, 11.347…11.794 mm above the inlet datum, with forward
speed 0.789…0.884 m/s. All **8/8 matched floor cuts** completed only the first
increment and fell off the long unsupported eastbound path (20.590–25.609 s);
none crossed the reader or a second collector aperture. The four elevated
crests, working one-shot launch and prefix collision path remained active.

`matrix/` contains the 16 full deterministic Rapier receipts as compressed
JSON, with raw quaternion snapshots, direction-bracketed events, and up to
250 decimated tail frames; `matrix/summary.json` independently audits ordering,
word arithmetic and the hinge holds. This is repeatability across the two
solver time steps and four initial bit patterns, **not** a tolerance experiment
across release offsets, phase shifts, friction, rebuilds or hardware.

```sh
./replay-case.sh 0 960 intact
./replay-case.sh 0 1920 intact
./replay-case.sh 0 960 return-cut
(cd matrix && sha256sum -c receipt.sha256)
for hz in 960 1920; do
  for initial in 0 1 2 3; do
    for arm in intact return-cut; do ./replay-case.sh "$initial" "$hz" "$arm"; done
  done
done
```

A fresh replay at both 00 rates after fixing scratch-file names matched the
original physics JSON byte-for-byte. The PID-name race in the first 00/1920
process affected cleanup only; the rerun exited cleanly. Reproducing remaining
matrix entries is supported by the same command; only the two full nominal
00 executions were independently rerun in this tranche.
