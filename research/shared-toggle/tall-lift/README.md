# Open-loop tall bucket: isolated transport witness only

A custom bucket is driven by a hypothetical constant-speed cam cycle,
modeled by fixed-time kinematic translation and tipping. No ball sensor
or bit signal affects that drive. Four contact surfaces form a floor,
two cheeks and a far stopper. The near end remains open for intake
and for release when the far end tips up. This is a prescribed
follower trajectory, not a qualified motor/cam or a stock part.

In this isolated collision fixture the 22 mm, 5 g ball is staged at
the archived left blind mouth with the recorded translational
velocity, **zero spin**, and one favorable cam phase. Capture brings
it nearly to rest, the deck supports it through the 205 mm bucket
rise, and tipping releases the same simulated body toward negative z.
With power disabled, the same tray catches it but does not lift or
release it. No full same-ball run from the switching mechanism.

Candidate near-lip crossing COM is (-227.51, 71.24, 444.59) mm
with velocity about (0, -0.640, -0.803) m/s. This is only 5.28 mm
above the *minimum* reader deck center height, below the staged
73 mm read entry, and hundreds of millimeters from the actual inlet.
The staged height is not itself the true inlet requirement. With
the measured vertical velocity, an unsupported continuation would
fall 5.28 mm in about 7.8 ms, advancing only about 6.2 mm along z.
Therefore this nominal lift is not qualified as a reader feed:
a real catch must be nearly immediate, locate the actual upstream
entry plane, demonstrate useful arrival velocity, and clear the
other assemblies. An isolated tray has no registered enclosure,
cam, return lane, period, phase tolerance, right-lane capture,
or repeated-call evidence.

Reproduce from here:
```sh
set -o pipefail
sha256sum -c frozen.sha256
bash replay.sh /path/to/umc | cmp - receipt.json
```

## What it would take to place this on the 3-D lattice

The repository's design unit is 60 mm at scale 1. `latticeComponent`
requires inlet/outlet anchors on outward-facing box boundaries at
whole- or half-cell coordinates; `placeOnLattice` requires integer
cell origins and quarter-turn yaw. These anchors are not ball centers.
For illustration, a conservative swept *body* enclosure for this
scratch tray alone uses 114 mm on either side of its cam pivot in UMC
y and z (max pivot-relative radius of the box corners is less than
114 mm), and 23 mm either side in x. Allowing the 205 mm rise and
placing that enclosure over the measured blind mouth yields cell
bounds min (-5,-4,6), max (-3,4,10), upper limits exclusive. This is
a conservative envelope, **not** a validated lattice placement or
occupied cell claim for a frame or connector.

The near face nominal external normal would be -z for both intake
and return in this proof of concept. The physical read entrance
accepts travel +z, so its external intake normal is also -z; the
return needs a connecting route that arrives from its front with
opposed port normals at the final connection, not a direct snap.
The release is also falling about 0.64 m/s. It does not satisfy
the existing staged reader family (COM near 90,73,5 mm, small x
offset, 0 to 0.10 m/s in +z and no vertical launch). No accepted
port anchor or port-to-cell mapping is defined for the current rig.
The next prototype needs a registered frame, explicit inlet and
outlet face anchors, geometry that returns the ball at a useful
reader intake condition, and the unchanged-reader/cut-path tests.
