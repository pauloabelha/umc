# Sharing the two phase returns

During Blind, control marble C takes the first return from the control rocker. The barrel must receive C and helper B before it can release the pair a second time. Only then can B reach the helper rocker's return. This causal order permits the two paths to use the same wheels. The [wiring](contract.mjs) still gives C and B separate paths to the first reunion.

The [passive Y](confluence.mjs) mates with both rocker exits. Their 68 mm separation, 10.203 mm height difference and 71.2 mm longitudinal stagger come from the actual [phase assembly](../shared-physics/components.mjs). The [relay](relay.mjs) installs a single bank heading away from the drum. Two quarter turns send it back. A third turn and a tapered collar deliver the marble to the collector. The guide and collar are custom fixtures. The usual restrictions on the [three-level wheel](../compact/wheel-protocol.md) apply.

## Phase bank in isolation

The [bench](relay-test.mjs) places one rolling sphere at the appropriate phase aperture. Each trial requires forward crossings of the Y outlet, every lift outlet in sequence and the final collector lip within 40 simulated seconds. No guide, force or observer varies with the expected result. The lip observation precedes the collector, so the bench cannot establish barrel readiness.

Use the original −4 mm feed offset for both isolated comparisons. The grid combines 540, 600 and 660 mm guide lengths, 0.39 and 0.69 m/s launch velocities, and 0, 0.33 and 0.67 s shaft offsets with each marble type. These speeds bracket the forward velocity in the [earlier simulation](../compact-room/physics.jsonl.gz). The 600 mm holdout combines 0.48 and 0.64 m/s, ±9 mm lateral offsets and 0.17, 0.50 and 0.84 s shaft offsets. Use 0.60 m/s at zero offset for the intact control and remove each wheel and the Y separately. Every recorded removal blocked delivery.

| Phase bank | Descent from H | Collector | Grid | Holdout | Intact | Removed, failed | Arrival range at 960 Hz |
|---|---:|---|---:|---:|---:|---:|---:|
| 4 wheels | 120 mm | merge2.right | 36/36 | 24/24 | 2/2 | 10/10 | 29403–31271 ticks |
| 3 wheels | 75 mm | merge3.right | 36/36 | 24/24 | 2/2 | 8/8 | 23262–25475 ticks |

The [records](relay.jsonl) give each trial's material, admission, shaft offset, cuts, ordered crossing ticks, terminal coordinates in metres and velocity in m/s. The complete room also has to hold one marble until the other arrives and survive repeated commands. See the [room protocol](protocol.md).

## Static screening

The [screen](screen.mjs) reads the mounted Rapier surfaces for both starting poses. It checks 13 wheels at three sorter descents, nine wheels at the same three descents crossed with three phase lengths, and eight wheels over the collector spacing, neck and lateral feed scans. The [66 records](screen.jsonl) include return against return, return against core and the merge2 bowl against merge3's feed. Six installations, all at 120 mm collector spacing, have two bowl-to-rail piercings each. Reject them. The other 60 pass this screen.

Retain adjacent socket crossings separately when overlap along one world axis is below 0.1 μm. The 316 such witnesses after float32 conversion have at most 0.061 μm overlap on that axis. The same test on the source-precision return surfaces at zero shaft phase detected no piercings. These checks exclude other pairs inside the existing core and cannot establish running clearance, containment, support or stock fit.

## Reproduction

From the booklet directory, with the repository dependencies installed, compare the fresh logs byte for byte.

```sh
set -eo pipefail
node joint-room/screen.mjs | cmp - joint-room/screen.jsonl
for layout in paired swapped; do
  for mode in grid held quick; do
    node joint-room/relay-test.mjs "$mode" "$layout"
  done
done | cmp - joint-room/relay.jsonl
```
