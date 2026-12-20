# Drop-in bridge seat: a static candidate

Add an 8 × 8 mm square keel beneath the existing relieved bridge. The keel drops into an 8.8 × 8.8 mm opening between four 1 mm walls, and lands on a flat stop. A single 8 × 8 mm pillar carries the socket to a hypothetical rigid datum at y=0. These are dimensions of a custom two-piece candidate, not a stock part or an established minimum. The bridge is lifted out vertically; no spring, fastener or restraint against deliberate lift is claimed. A child could align the two shapes and lower one into the other. The square keel does **not** prevent a child from inserting the bridge backwards or sideways; a genuinely keyed toy needs asymmetry or visible indexing and a check of wrong insertion.

    inclined bridge   __________________
                           | keel |
                      |    |______|    |  ← socket walls
                      |________________|  ← stop
                           |pillar|
                        hypothetical rigid datum

Nominal seated translational play is ±0.4 mm along each horizontal axis with orientations fixed. The keel remains vertically engaged by 3.35 mm after a 0.5 mm upward translation, while the lowest deck lies 0.249 mm above the tops of the walls at its lowest allowed y (seated on the stop). The keel intersects the plate interior by at least ~0.319 mm at the center slice, so it can be modeled as a single manufactured feature, not as a mechanically detached box. The fall-to-seat fit comparison is nominal, without cradle-to-keel combined errors, rotation, warping, strength, or a verified collision-free approach past complete surrounding hardware.

| Control or candidate | Fixed box clearance over ±0.50 mm translation cube | Moving rotor clearance over cube and all phases |
| --- | ---: | ---: |
| Bridge without seat | 0.082820 mm | 53.541269 mm |
| Seated assembly, including bridge | 0.082820 mm | 53.541269 mm |
| Added socket, pillar, and keel only | 3.792763 mm | 58.591269 mm |
| Deliberate intrusion | 12.623235 mm | Rejected; shared interior point at phase zero |

Only the third and fourth ferries' mathematical geometry is included in this clearance model. Foreign fixed pairs use SAT axis support bounds. For rotor sweep, the actual drive right-multiplies by a rotation about local Z. For each box vertex p in rotor coordinates, write world z as a constant containing the mounted axis anchor and p_z, plus a sinusoid of amplitude hypot(p_x,p_y) times the length of the world-z projection of the two transverse basis axes. Extremizing this exact projection over every vertex encloses the entire rotor continuously, independent of phase or phase sampling. The sweep rejects the intruder, whose center is also constructed as the transformed center of a solid rotor child at phase zero. Positive bounds are conservative and use ordinary floating point, not interval arithmetic.

The modeled rigid datum still needs a mechanism that locates both floors relative to the socket. The support is a geometric placeholder for a base attachment, not evidence that practical construction holds alignment or that the marble clears the seam. No full-build clearance or loaded Rapier trial. Next: independently test a rigid registration detail, an unambiguous insertion orientation, and supported full-build geometry before any loaded proof.

```bash
sha256sum -c frozen.sha256
bash reproduce.sh /path/to/umc | cmp - receipt.json
```
