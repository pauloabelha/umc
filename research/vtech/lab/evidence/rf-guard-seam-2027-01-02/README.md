# RF Guard: the barrel entrance is not translation-invariant in this candidate

The previous connected Guard reached the low RF's FLIP inlet but failed to
complete the nonzero branch. This study does not change geometry, magnet
strength, gravity, or energy. It adds passive contact observations to both
previous continuous histories, truncating them after the relevant seam.

## Observed in the continuous world

All 97 events in the 0100 prefix and all 44 in the 0001 prefix (excluding
the new spin measurements) match the earlier trajectories exactly. Before
each first return the local resident is held and both phase rockers are 1.
The decisive contact is not the wheel or the merge: the first impulse
55 ticks after the merge3 outlet crossing is on the **same tray side rim**.

| Original case | RF | First rim impulse (N s) | Maximum impulse in next 600 ticks (N s) | Contacts with helper | Next relevant crossing |
|---|---|---:|---:|---:|---|
| 0100 | B/X | .001684 | .002716 | 155 | B.out |
| 0100 | A/X | .004828 | .007975 | 0 | D.right |
| 0001, 240 mm passive uphill | A/X | .003575 | .006927 | 0 | D.right |

The close inlet translations, velocities and spins do not imply a safe
transfer. The two failing control marbles ricochet off the side of the
barrel without contacting the resident and reach the data rocker route.
The comparison is observational; it does not establish which local variable
caused the impulse difference.

## Counterfactual open-fixture tests

For each of these three observed incoming samples, replay at either the
merge2 outlet (including the subsequent merge3 guide) or merge3 outlet.
The original room profile is mounted from the same code; preload a fresh
resident at the normal mouth and wait 1.5 s. Cross two data poses, four
global translations (x = 0/8 m, y = 0/−.30 m), and recorded/zero spin.
Each arm has 48 runs, with a 4 s observation horizon. Measure the first
B.out, D.left/right, S0/1.control crossing, escape or timeout. This is an
injected suffix, not a continuation: the solver contact history, resident
position and other live states are not restored, and no marble is re-seeded
in the actual continuous Guard.

| Replay boundary | Recorded spin, C reaches B.out | Zero spin, C reaches B.out |
|---|---:|---:|
| merge2.out | 4/24 | 24/24 |
| merge3.out | 0/24 | 14/24 |

The variation with translated pose (including different freshly settled
helper coordinates) shows that this implementation cannot assume
translation-independent exact dynamics. Recorded spin matters; arbitrarily
zeroing spin is not a permitted physical fix. B.out is only a seam
observation, not proof of a complete Blind operation or restored helpers.
Indeed the successful continuous B sample need not replay successfully in
a fresh world. A marble-only numerical boundary vector is not a sufficient
description of all relevant state for this candidate.

The next engineering question is whether an actual passive approach can
deliver a robust range of spin and position into the tray, with no hidden
velocity reset or altered stock geometry. The stock M-18 and merge geometry
are not measured; do not present these results as stock VTech validation.

## Replay

From the repo root, with installed dependencies:

```sh
d=research/vtech/lab/evidence/rf-guard-seam-2027-01-02
node "$d/diagnostic.mjs" 420 0100 --complete | cmp - <(gzip -cd "$d/diagnostic-0100.json.gz")
node "$d/diagnostic.mjs" 190 0001 --complete --rise=.24 | cmp - <(gzip -cd "$d/diagnostic-0001.json.gz")
node "$d/replay.mjs" --merge2 | cmp - <(gzip -cd "$d/replay-merge2.json.gz")
node "$d/replay.mjs" | cmp - <(gzip -cd "$d/replay-merge3.json.gz")
node "$d/verify.mjs"
(cd "$d" && sha256sum -c SHA256SUMS)
```

The continuous receipts were independently checked against the earlier event
prefixes. The two replay arms were executed twice with identical rows. The
public Component protocol now resolves any nested port alias via one
`portPath` traversal; the connected monitor uses this path for public
terminals, without following internal wires or knowing a component kind.
The existing renamed RF READ/FLIP continuous receipt replayed byte for byte.
The full unit suite passed 269/269 and the two book browser smoke tests
passed at 390 and 1440 px.
