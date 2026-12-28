# Barrel → sorter: outlet-state and gap stress (28 Dec)

**Candidate simulations, not a connected stock assembly.** M18 smooth tray has
an unmeasured T08-family receiver. M56 uses a synthetic inlet fixture, not a
validated feeder. These results do not establish refinement across the seam.

The original 85 smooth-tray trials replay identically (80 passing pairs) after
adding read-only velocity, angular velocity and quaternion at the actual
observed outlet. All prior positions, times, states and verdicts matched.
Longitudinal outgoing velocities: ordinary 0.530–0.771 m/s (median 0.639);
metal 0.619–0.685 m/s (median 0.654). Transverse position ranges approximately
−0.260 to +0.260 cells.

Replay the successful outlet pair time differences and material order at the
*same synthetic inlet pose* in M56, using frozen field and geometry. The
nominal fixture is s = −0.075, gap = 0.14, normal speed = 0.16 m/s,
tangent speed = 0.35 m/s, offset = 0. This is deliberately not a mapping of
outlet momentum or position; it isolates the timing constraint.

- 80/80 matched solo pairs pass (160/160 single injections).
- 64/80 paired requests pass (144/160 accepted and correct individual outputs).
- All 16 failures are admission refusals: 10 actual inlet occupancy and
  6 existing admission guard. No accepted ball had a wrong or missing exit.
- At measured outlet gaps ≤ 50 ms: 0/13 pass as paired requests; at ≤ 100 ms,
  32/48 pass. Results apply to this single fixture, not every physical inlet.
- A complete B.out → X.in route must carry position, velocity, spin, material,
  spacing, and readiness, never silently delay, discard, or teleport marbles.
  A differently spaced/laterally separated inlet might work, but must be
  justified by actual connecting geometry.

Raw receipts: umc-m18-smooth-exit-state.jsonl and umc-m56-barrel-gap.jsonl.
Reproduce from repo:
```
node research/vtech/lab/booklet/m18/test-dynamics.mjs --smooth
node research/vtech/lab/m56/test-barrel-gap.mjs
```
