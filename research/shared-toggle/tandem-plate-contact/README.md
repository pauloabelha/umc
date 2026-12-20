# Solid versus same-shape plate sensor

Same collider handle and body mapping in both installed arms. Sensor
mode changes only the plate's Rapier sensor flag; the same vertices
remain. Absent and solid transport summaries reproduce the original.
Only the solid arm reaches the second crest (9.205208 s). The sensor
intersects the marble but stalls before the second inlet, as does
the absent arm.

The solid ball/plate pair is present for 181 samples, with 167
tracked-point manifold records, but zero sampled solver points.
No undefined names occur. The sensor intersects from 5.198958 s to
timeout. Thus collision-enabled status is necessary in this frozen
matched trial; direct support forces or the exact continuous collision
sequence are not established.

From UMC root:
```sh
D=research/shared-toggle/tandem-plate-contact
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/reproduce.sh" | cmp - <(gzip -cd "$D/receipts.json.gz")
```
