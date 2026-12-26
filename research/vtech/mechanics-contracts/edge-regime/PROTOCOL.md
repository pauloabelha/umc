# Edge regime checkpoint
Use the previously frozen 42 ramp-lip receipts, without additional simulation
or tuning. Derive an ideal single-contact rigid-sphere edge model, explicitly
distinguishing the cuboid centerline lip from its actual top-edge corner.
For the existing radius/speed box and nominal friction 0.1, check exact
rational bounds on normal reaction and required friction at the initial
angle, sin(theta)=0.1 and sin(theta)=0.2. Prove positivity of normal reaction
through this interval and forced failure of continuous static rolling before
sin(theta)=0.2. These are *conditional* statements about an ideal model.
Compare pre-first-rocker samples in the frozen receipts: count floor solver
contacts versus strictly positive reported normal impulses, maximum number
of ticks after lip on each definition, sample range of sphere-to-edge radial
error and tangential slip when normal impulse is positive. Retain individual
case results and any competing contacts. A positive stored manifold impulse
is distinct from a solver-active predictive contact, and neither is a direct
continuous force measurement. Do not infer exact slip onset or separation
from a sampled manifold. No fitting or hardware claims.
