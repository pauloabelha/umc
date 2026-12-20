# Wide axial slot: clean solver fit, persistent release losses

Move each split rail 1 mm farther from the center: gap 14 mm, up from
12 mm. Guide orientation, length scale, timestep and collision settings
are unchanged. Disjoint z ranges give 2.689 mm clearance, above the
registered 2.5 mm gate. Empty gate then requires an *articulated Rapier*
sweep across ±0.82 rad with zero solver contacts at all three rates in
both directions. A test-only velocity drive moves the empty hinge; no
drive enters the loaded experiment. The first 3 s motor trace was too
short to reach the far endpoint, so it was retained and duration alone
extended to 5 s. All six complete sweeps pass.

Only after the empty gate, reuse the previous held-out offsets unchanged:
±3, ±2 and 0 mm in x, ±1.5 and 0 mm in z, both signs and three rates.
Disable the guide with sensors in matched controls.

| Hz | Active: passive release and unloaded settlement | Guide sensor | Arm/guide solver contacts |
|---|---:|---:|---:|
| 960 | 21/30 | 0/30 | 0/60 |
| 1920 | 24/30 | 0/30 | 0/60 |
| 3840 | 24/30 | 0/30 | 0/60 |

All active cases cross once, receive guide contact after midpoint, and
settle. The 21 failed cases remain in contact with the pocket at 2 s.
Both fine rates fail the same mirrored ±2 mm longitudinal offsets
regardless of z parameter. This repairs solver fit, not release
reliability. No repeat or common input/output, no physical bench evidence.

    export UMC_REPO=/path/to/umc
    node empty.mjs > empty.json
    node guide.mjs > runs.json

The empty-short.json receipt uses the otherwise identical script with 3 s.
For overall acceptance check both pass and firstArmFinger === null; no
loaded case registered arm/guide solver contact here.
