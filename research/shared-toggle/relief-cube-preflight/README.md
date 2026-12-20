# Relief-cut join: continuous translation cube, static only

[Protocol](PROTOCOL.md) · [machine receipt](receipt.json)

Frozen geometry from the preceding relief experiment: remove 1.25 mm from each of the adjacent third-ferry outlet floor and fourth-ferry inlet floor lips, retaining the beveled bridge. This is a custom modification, not a qualified stock assembly, and does not include a locating cradle.

| Evidence | Unrelieved | Relieved |
|---|---:|---:|
| Fixed pairs separated over complete ±0.50 mm plate translation cube | No | Yes |
| Corner poses with at least one intersecting fixed box | 8/8 | 0/8 |
| Worst fixed-pair separating plane bound | −0.532083 mm | +0.082820 mm |
| Worst center-lane longitudinal unsupported span | 0.550 mm | 1.800 mm |
| Worst center-lane height mismatch, either sign | 0.501 mm | 0.501 mm |
| Maximum level-edge chord sag for a 22 mm ball | 0.00344 mm | 0.03688 mm |

## Why the result is not just eight points

For each pair, candidate normals come from plate and box face normals and edge cross products. Project both bodies onto a unit axis n. The plate's interval translates by dot(n,d), which has absolute value at most 0.50 mm times the sum of absolute components of n throughout the cube. Subtract that bound from each nominal directional gap and take the best axis/direction for the pair. Positive margins are sufficient for every allowed translation, even between measured corners. Nonpositive margins alone are inconclusive; the unrelieved case actually intersects at all eight corners. These are floating-point geometric bounds without interval roundoff verification or a Lean certificate.

The longitudinal spans and signed top steps used by the simplified center-lane model are affine in the plate translation. Their maxima (or the maxima of their absolute values for the steps) are attained on cube corners. The level-edge sag increases with nonnegative span over this range. This does not guarantee sufficient kinetic energy to climb a positive step, off-center capture, drive clearance, rotation tolerance, combined floor/plate manufacturing errors, or mounting repeatability. No Rapier or physical run. A cradle and tolerance sweep of the moving envelope remain prerequisites for a loaded experiment.

```bash
sha256sum -c frozen.sha256
bash reproduce.sh /path/to/umc | cmp - receipt.json
```
