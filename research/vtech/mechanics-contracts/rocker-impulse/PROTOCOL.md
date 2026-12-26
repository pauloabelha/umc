# Frozen model observation: divider, board and pose change
Run the same 42 nominal/corner releases as ramp-lip, 1/960 s timestep,
unchanged source Rapier 0.20.0 world, no steering and no reset. Insert
read-only collider identity map from source child order and expose manifold
data through the world. Record every positive stored rocker normal
impulse (strict >0, additionally report a 1e-8 N s threshold), the raw
local contact positions/normals and flipped flag, both tangent impulse
coordinates, friction, and all competing body contact summaries.
Record all sampled states from first rocker solver contact through original
logical exit, retaining the preceding sample. Compare actual first positive
impulse collider (board vs divider), angular pose change >0.01 rad from
initial stop, zero crossing, and final outlet. Inspect manifold geometry
and compute signed normal moment arm about the hinge using source child
offset, validating normal direction against local point; distinguish
observed stored impulses from instantaneous physical forces or exact
impact events. Do not assume initial contact flips the rocker. If a trace
has no positive impulse, misses the pose/event threshold, or contradicts
the hand model, retain it. No parameter tuning, no hardware claim.
