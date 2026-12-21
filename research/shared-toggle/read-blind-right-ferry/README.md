# Original right blind dock: reject before loaded run

The intact F read→blind assembly was not altered. We appended only
the archived right-side powered ferry shape, at its exact previously
simulated origin and yaw. The planned nominal, early-rotor cut and late-
rotor cut stay unexecuted: **the stationary mating geometry fails**.
No new phase, body motion or rollback is necessary to explain this
failure.

| Exact fixed-shape pair at the blind seam | Best normalized separating-axis gap |
|---|---:|
| Right ferry inlet floor vs blind collector floor | −0.388 mm |
| Right ferry inlet floor vs blind collector side1 | −0.388 mm |
| Right ferry inlet wall1 vs blind collector floor | −1.034 mm |

A negative value on every tested axis means overlap for these
oriented boxes, not merely intersecting bounding boxes. The first
and second lift assemblies remain clear by **313.068 mm** along
world Z even with full wheel sweeps. The only other reported near
pair is F's already named numerically touching crest-floor mate.

For the wall-floor pair, the largest signed gap is −1.034 mm, so
any rigid-translation-only repair of its relative pose needs at
least **1.054 mm** of magnitude to admit a separating axis with
the 20 µm clearance in the frozen gate: projection on any unit
axis changes by at most the translation norm. This is only a
necessary lower bound, not a sufficient translation, nor a limit
on trimming or rotations. A change to the right input pose could
also create a gap and lose the qualified aperture. None was made.

The archived mirrored trials may still have moved the ball in a
solver that admits intersecting fixed solids. This check corrects
their buildability interpretation; it does not invalidate the
previously recorded kinematic events. It does not establish an
autonomous chain, a timing failure, an invariant hardware
obstruction for alternate mounts, or any B→R return.

```sh
sha256sum -c frozen.sha256
sha256sum -c receipt.sha256
./static.sh | cmp - clearance.json
```
