# Exact translated third ferry, an exploratory witness that fails the frozen gate

Reusing the first-to-second displacement gives third origin
`[-0.25398092591762547, 0.0019776112031936607, 0.882]` m
(see receipt for full numeric precision). Projected exact all-phase complete
assembly gaps are 9.255 mm for adjacent ferries, larger than the old
2.422 mm conservative bound. Nonlocal assembly and plate gaps are positive.
The matched plate/assembly geometry still has only 0.049 mm minimum nominal
fixed clearance. This is not manufacturability evidence.

The third-inlet, rotor and crest times in the solid-third-plate arm were
9.272917, 9.425000 and 13.206250 s; the single marble reached +73.075 mm
(only +0.075 mm relative to starting center height), with bit at the
right detent. In the no-third-plate arm neither the third inlet nor rotor
nor crest was reached. Neither arm was reinserted.

**Frozen prefix check failed:** relative to the original loaded tandem,
the second inlet was a tick later in the solid-third-plate arm. The
second crest came 3 ticks earlier with the third plate and 5 ticks
earlier without it, outside the declared one-tick bound. First outlet
reach remains an observed simulator event, but the result does not
qualify the extension, and we did not retune or relax the criterion.
The observed sequence does not include a route back to an actual reader.

From checkout root:

```sh
D=research/shared-toggle/third-ferry
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/check-clearance.sh" >/tmp/third.json 2>/tmp/third-z.json
cmp "$D/clearance.json" /tmp/third.json
cmp "$D/exact-z-and-nonlocal.json" /tmp/third-z.json
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```

## What changed before the third handoff?

The probe creates the third ferry at world initialization in both new arms,
and creates the extra plate at initialization in the solid arm. Original
collider geometry, mass, gravity, time step and drive prescriptions stay
unchanged; this does not imply bitwise-identical solver evolution. Comparing
full saved snapshots (position, velocity, mechanism poses, and tick), the
no-plate arm agrees exactly through second rotor contact. The solid arm
agrees exactly through first rotor contact; first crest is a tick later,
second inlet a tick later, and second rotor has a different snapshot at
the same tick. The sampled counters are accumulated over the run, not timestamped.
The control records third-inlet-floor contacts despite no third inlet
plane crossing. No time-local causal finding about the early shifts
follows from these sparse snapshots.

Next diagnostic, before any route changes: use the unchanged geometry and a
tickwise observer to compare marble pose/velocity, rocker and drive pose,
and timestamped manifold and solver contacts, from before first crest to
second crest. Include original tandem, third bodies and plate installed
with active collisions, and identical registered extra bodies with
interaction groups excluding the ball. If divergence precedes any physically
eligible pair and persists with inactive interaction, it is not evidence
of physical assistance from the third stage. If first divergence coincides
with a feasible contact and vanishes when isolated, inspect that pair.
Do not make the result pass the original frozen prefix gate.
