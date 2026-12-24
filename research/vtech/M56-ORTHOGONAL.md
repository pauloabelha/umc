# Corrected closest-point diagnostic

The old side-profile model clamped the ball's horizontal coordinate. This
is not the closest point on a sloping strip. For centreline y = h - sx,
the Euclidean projection of (x,y) onto the segment is at
u = clamp((x + s(h-y))/(1+s²), 0, L). At an interior projection the force
vector has zero tangent component; the old horizontal approximation did
not have that property. The finite distributed-potential model is a
separate experiment and is not changed here.

Keep all geometry, gravity, field magnitude law, material parameters,
injection conditions, time step and outcome thresholds from the original
96-trial screen. Change only the nearest-point calculation. The original
replayed byte-equivalent as JSON, and the corrected screen preserved every
ordinary and zero-field trajectory exactly.

| Material | Old near-region | Corrected near-region | Old far | Corrected far |
|---|---:|---:|---:|---:|
| ordinary | 30/48 | 30/48 | 0 | 0 |
| metal | 20/48 | 11/48 | 0 | 0 |

Nine metal trials changed classification from near-region to eight
unclassified and one escape. No far-region event appeared. Thus the
spurious tangential force is a genuine modeling defect, but removing it
did not itself realize separated outputs. Neither region crossing nor
lack of crossing establishes a stock receiver. This comparison does not
qualify stock M56 or falsify the manufacturer's material-routing intent.

Reproduce with the repo's pinned Rapier 0.20.0:

    node research/vtech/src/m56-sideprofile.mjs > /tmp/old.json
    node research/vtech/src/m56-sideprofile-orthogonal.mjs > /tmp/new.json
    python research/vtech/src/m56-orthogonal-compare.py /tmp/old.json /tmp/new.json

The compressed full corrected trajectory and paired summary are retained.
Next physical obligation remains actual feed and far-end guide geometry
from the manufacturer's B02/B05/T17 layout, then a measured material law.
