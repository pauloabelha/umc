# First joined selector/cam geometry: negative

The downstream cams are physically on the same revolute body as the
selector. For each initial pose, a mirrored spherical cam is centered
82 mm outboard and 98 mm below the pivot (the matching cam is placed by
transforming that nominal world offset into part coordinates). A second
pair shifts 50 mm in z, giving a separately launched actuation probe T.
T has no stock handoff geometry or merge; it is not a qualified blind lane.
S begins above the selector and includes the physical center divider.
The only state-dependent choice is the initial detent pose; S launch is
identical in both states. The inward T launch condition is mirrored by
initial state, so T tests a cam collision only, not state-blind entry.

Passing S requires physical capture, strictly earlier than first cam
contact, and exactly one latch crossing with final magnitude >.60 rad on
the new side. The sign convention is checked using the recorded pose.
The no-cam control uses sensors rather than removing cam mass.

| Hz | S clear | S clearance before cam | S flips once and holds | T contact | T flips once and holds |
|---|---:|---:|---:|---:|---:|
| 960 | 18/18 | 18/18 | 0/18 | 18/18 | 0/18 |
| 1920 | 18/18 | 16/18 | 0/18 | 18/18 | 0/18 |

All enabled cases made cam contact; in both lanes and all trials the
latch never reached its midpoint. With cams set to sensors, S still
cleared in 36/36; neither lane registered cam solver contact or a flip.
At 1920 Hz, two S cases touched the cam one sample before full divider
clearance (0.521 ms). A race is therefore still possible when actuation
is made effective. At 960 Hz it appeared safely ordered on this grid.
Do not treat fine-step sensitivity as a proven physical failure rate.

Run with UMC_REPO pointing to an npm-installed UMC checkout:
`UMC_REPO=/path/to/umc node coupled.mjs > rerun.json`.
The output reproduces the archived 144 rows byte-for-byte. No repeated
public calls were attempted because no first call passed. Next use
the contact phase, lever arm and energy budgets to redesign the pad,
not a smaller tolerance band or a convenient timestep.
