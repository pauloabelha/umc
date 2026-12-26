# Lift capture: separate waiting from transport

All four diagnostic replays exactly match the frozen uninstrumented
terminal result, tick, peak height and all 10 Hz positions/velocities.
78,206 per-tick records with rotor transform, ball spin, and read-only
contact summaries are archived in capture.json.gz. Original 30 local
dependency hashes match; only the isolated physical backend copy
contains extra observer code. No modified dynamics.

| Hz / release phase | Positive contact pocket IDs (consecutive duplicates collapsed, gaps omitted) | First 30 mm | First 60 mm | Outcome |
| --- | --- | ---: | ---: | --- |
| 960 / 1 | 1, 2 | 2.400 s | 3.082 s | exit 4.0875 s |
| 1920 / 1 | 1, 2, 3 | never | never | escape 2.496875 s |
| 3840 / 4 | 5, 6 | 3.0258 s | 3.7081 s | exit 4.6927 s |
| 7680 / 4 | 5, 6, 7, 0 | 5.0246 s | 5.7078 s | exit 6.7010 s |

First positive rotor contact is almost identical within each pair.
The escape contacts successive pockets, then loses rotor contact at
2.05156 s, floor contact at 2.27135 s, and falls. Contact alone does not
establish capture. Neither a new pocket contact nor height alone means a
safe handoff. No physical trial or validated integration.

In the three successes, after the first crossing of the descriptive
30 mm height threshold, reaching 60 mm takes 0.682292–0.683203 s,
and first exit takes 1.666927–1.6875 s. The 2.00833 s difference
between the two fine phase-4 exits has almost entirely accumulated
before the first 30 mm threshold. This supports the candidate division
into entry capture/retention, followed by transport/discharge, without
claiming numerical convergence or a guaranteed capture threshold.

## Exploratory geometric normalization

Use the observed rotor quaternion to transform the marble center into the
rotor frame, select the closest of the eight source pocket centers, then
rotate by the negative index angle to align that pocket to the reference
center (0,-55,0) mm. This does not change the simulation or its state.
Coordinates at the first 30 mm threshold are:

| Hz | closest pocket | canonical x, y, z (mm) |
| ---: | ---: | --- |
| 960 | 2 | (4.214, -58.374, -9.016) |
| 3840 | 6 | (4.230, -58.464, -9.011) |
| 7680 | 0 | (4.196, -58.418, -9.027) |

Different pocket indices and different arrival times lead to extremely
similar relative positions; radial offset from the nominal reference
center is 5.399–5.467 mm in the wheel plane. This is descriptive
symmetry reduction from just three selected successes, not an admissible
envelope. It motivates a future rotor-relative capture contract
including full position, relative linear/angular velocity, support
contact, uncertainty and bounded retention. The pocket center is source
geometry, not a measured hardware dimension. Actual finite retention
and successful discharge for every admitted state remain to be proved.
The escape prevents unconditional progress. No new Lean claim.

## Reproduce

    tmp=$(mktemp -d)
    python prepare.py /path/to/pinned/umc "$tmp"
    node capture.mjs "$tmp" | gzip -n > /tmp/capture-new.json.gz
    python verify.py > /tmp/capture-summary.json
    cmp summary.json /tmp/capture-summary.json
    sha256sum -c SHA256SUMS

The verifier checks the archived raw diagnostics against the exact 10 Hz
and terminal samples from lift-convergence. The source copy's patched
backend digest is in instrumented-hash.txt. The per-tick diagnostic
records are observations of stored solver impulses, not force histories
or proof of continuous-time impacts. The code never uses a contact
receipt to steer a ball. All archived prior misses remain counted.
