# The counterweights unload the linkage; the dry gate still fails

Rapier 0.20.0, spring cut in both static worlds. At the original bottom
pad pose the gate's own weight accounts for roughly 9 mN of measured
pad reaction in this pair. Both rates meet the frozen static effect test.

| Rate | Pad reaction, normal → balanced (mN) | Worst overlap, normal → balanced (mm) | Mean opening, normal → balanced |
| ---: | ---: | ---: | ---: |
| 960 Hz | 15.216 → 6.305 | 0.495 → 0.204 | 75.44° → 78.94° |
| 1920 Hz | 15.273 → 6.305 | 0.494 → 0.202 | 75.91° → 78.96° |

On the original dynamic pad profile, both arms use the same explicit
torsion law. The dry gate still fails intact at both rates, even though
both pad cuts and both rod cuts pass in each arm.

| Rate | Worst hold angle, normal → balanced (≥75°) | Peak overlap, normal → balanced (≤0.25 mm) | Bearing residual, normal → balanced (≤0.25 mm) |
| ---: | ---: | ---: | ---: |
| 960 Hz | 67.44° → 70.51° | 1.196 → 0.990 | 0.353 → 0.240 |
| 1920 Hz | 69.07° → 71.38° | 1.174 → 0.960 | 0.174 → 0.117 |

These comparisons hold the torque law constant; they do not claim
identical dynamics to the earlier acceleration-based motor. The
spring-cut static residual of about 6.3 mN is comparable to existing
follower and rod control loads, not proof of their individual shares.
Geometric separation by x is for this dry mechanism only. The angle and
overlap failures prevent a loaded trial. No hardware, new route or
universality claim follows.

Reproduce from the repo root:
```sh
cd research/shared-toggle/lift-link-dock
node probe.mjs --balance-sweep > /tmp/umc-balance.json
sha256sum -c balance.sha256
```

Next experiment: test whether a much weaker torsion element can close
the balanced gate after unloading, while an explicit unilateral solid
stop bears the closed-seat load. Predeclare a small torque bracket from
measured closure time and the two-rate dry load budget, then retain the
same cuts and overlap limits. A stop is not a substitute for the
separate same-ball handoff test.
