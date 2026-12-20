# The earlier drift does not require contact with the third stage

An observer-only replay of the solid tandem reproduces its saved
snapshots through second crest exactly. The replay with the third stage
reproduces both archived full trial summaries exactly. (See verify.py.)

| Third assemblies at startup | First differing tick | Second crest | First extra manifold | First extra solver contact |
| --- | ---: | ---: | ---: | ---: |
| None | — | 9.205208 s | — | — |
| Third ferry, no extra plate | 5212 | 9.200000 s | 8862 | 8862 |
| Third ferry and extra plate | 4542 | 9.202083 s | 8822 | 8867 |
| Third ferry, no extra plate, isolated | 5212 | 9.200000 s | — | — |
| Third ferry and plate, isolated | 4542 | 9.202083 s | — | — |

In each isolated case, collider registration, shape and ordering are
unchanged from its active pair, but interaction groups are set to zero
for the new ferry and any extra plate. No monitored extra pairs with
previous parts or ball appear through tick 9360 in either isolated arm.
The first divergence reproduces the complete first differing snapshot
(position, velocity, rocker pose) exactly with isolation: bare initially
differs by ~0.061 µm position and ~0.037 mm/s velocity; solid by ~1.23 µm
and ~0.178 mm/s. Those differences concern the ball; the rocker snapshot
at the first differing tick is unchanged. The first active extra plate
manifold reports no sampled solver points. Only the active solid arm
reaches the third crest.

The original upstream timing gate still fails. The mismatch does not
require a physical contact by the new pieces, so its sign does not
measure mechanical assistance. Registration dependence is established
for this simulation; the solver or broadphase mechanism is not isolated,
and this is not a guarantee that a different registered scene has a
predictable tolerance.

From the UMC checkout root:
```sh
D=research/shared-toggle/third-timing-audit
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
python "$D/verify.py"
```
