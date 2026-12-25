# Adder stock qualification gate

The active housing-aware model has 250 leaves: seven retained-state levers,
five M03 bowl models, five T10 spiral models, 41 M09 wheel models, 67 B01
junctions and 125 modeled rails. Its 255 exact frame mates are not a
certificate that these plastic parts connect or operate in reality.
Neither the model mesh nor its voxel projection is a measurement.
Of these mates, 226 match an illustrated source family, ten involve
unqualified funnel captures, and nineteen involve an unidentified toggle.
The complete candidate has no nonmating overlaps on its coarse occupancy
screen, but a separate support-column attempt found 327 coarse conflicts.
The 156-leaf predecessor is retained as a regression, not the active layout.

The terminal exits are declared boundary ports, not physical catchers.
The initial marble may be placed at its declared entry; a supported
stock insertion/release mechanism remains to be qualified. At a return
boundary the cursor cannot reappear except through connected transport.
Do not infer the unknown toggle's stock identity from its modeled color.

## Measurements that unblock the design

Use a single stock sample of each part, retain original photographs or
video, label exact kit/model/part IDs and record uncertainty. The same
record then defines the geometry and local transition semantics. No
measurements should be filled from the model predictions.

| Component | Minimal decisive measurement |
|---|---|
| Reported green T lever | Identify part/kit; one top view and two side views with ruler; for both initial orientations, release one marble ten times, recording exit and final orientation. Then test 20 successive releases without manual reset. |
| B01 / B02 / P01 and rail variants | Measure base pitch, actual mating faces (positions and normals), channel height and support seat; assemble alternating B01–rail–B01; record ten traversals without resetting the track. |
| M03 / T10 collector | Measure stack and outlet datum; verify two separate incoming channels can capture from the desired horizontal approach without lip strikes or overshoot. Ten trials per entrance, alternating entrances too. |
| M09 wheel | Measure actual inlet/outlet and amount of lift, dwell/release positions, exit mating and clearance. Record ten independent and twenty successive lifts; two wheels separated by real rail/junction if needed. |
| Terminal boundary | Provide actual supported input cradle and terminal halt/overflow catcher, with no unreachable or unseated parts. |

After the measurements, reroute the complete 3-bit adder with an exact
measured catalog. No direct rail-to-rail joint unless observed. Require
every path to use physically connectable parts, include all supports and
power returns, check moving-part swept envelopes and collision clearance,
and validate actual trajectories. Only a complete all-64-pair repeated
physical test qualifies the construction under the tested conditions.
Static meshes and cube occupancy must use that **same placement** and
same execution identity, not independently reconstructed geometry.

## Machine-checkable negative evidence

`test-stock-adder-qualification.mjs` derives missing evidence for the
executed assembly, not the plan's self-reported status; passing forged
stockFit and clearanceCertified flags does not change the audit.
`test-collector-topology-mutations.mjs` individually cuts each model
wire and displaces each model leaf. All must fail construction. These
tests close model binding only; they cannot close the stock qualification
gate by switching flags or drawing a more realistic skin.
