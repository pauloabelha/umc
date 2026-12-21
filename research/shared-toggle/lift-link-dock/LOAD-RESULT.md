# The spring explains part of the strong load, not enough

This 2×2 dry diagnostic keeps the rod attached in both arms. Stopping the
gate spring therefore retains the link and gate geometry and gravity.
Each pad position was held for one 0.3 s observation window after a
settling interval. Compare the bottom-position pair at both rates:

| Rate | Spring | Mean reaction | Mean aperture angle | Worst plateau overlap |
|---|---|---:|---:|---:|
| 960 Hz | Present | 22.287 mN | 72.73° | 0.726 mm |
| 960 Hz | Cut | 15.216 mN | 75.44° | 0.495 mm |
| 1920 Hz | Present | 22.498 mN | 73.49° | 0.729 mm |
| 1920 Hz | Cut | 15.273 mN | 75.91° | 0.494 mm |

The paired force reductions, 7.071 and 7.225 mN, and the overlap reductions,
0.231 and 0.236 mm, fall below both predeclared effect thresholds.
The spring contributes, but that alone is insufficient quantitatively.
A comparison is at equal pad displacement, not at equal angle.
The unmodified dynamic profile with the spring cut opens enough
(75.55°/76.28°) but still fails the original 0.25 mm overlap gate
(0.484/0.456 mm); 960 Hz also still fails bearing residual (0.345 mm).

Next screen a physically mass-balanced gate about the hinge without
removing its spring or secretly reducing effective contact work:
quasi-static residual with the spring cut is ~15.2 mN, compared with
~5.2 mN incremental held follower force above its weight. This gap
does not on its own prove that gravity is the only remaining load.
An explicit balancing mass should oppose blade weight along the full
stroke, at the cost of inertia. Compare balanced and unbalanced under
both solver rates, retaining reset and null force-path controls.
Determine whether a closed hard stop can resist admissible ball impact
by geometry independently of opening force. No physical clearance,
transport, manufactured force measurements, or marble admission.

From repository root:

```sh
node research/shared-toggle/lift-link-dock/probe.mjs --load-sweep > /tmp/umc-link-load.json
(cd /tmp && sha256sum -c "$OLDPWD/research/shared-toggle/lift-link-dock/load.sha256")
```
