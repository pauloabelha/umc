# Rocker: mass and mass-distribution sensitivity

## Question

The proposed t-gate geometry uses two cuboid collision shapes, but the original
source assigns a 1 g total rocker mass, 80% to the vertical divider. The
nominal cuboids are 90 × 4 × 44 mm and 4 × 25 × 44 mm. Summing collider volumes
gives 20.24 cm³, so the original masses are not those of a single homogeneous
solid. This is important if a physical prototype is fabricated from the
visible shapes rather than from measured inertia.

At a purely hypothetical 1.2 g/cm³, the sum-of-collider-volume convention gives
24.288 g with 21.739% at the divider. A physically fused solid would subtract
the 0.352 cm³ overlap: 19.888 cm³ and approximately 23.866 g at that density.
We do not claim any material value is measured, nor that a printed shape
exactly has this mass distribution.

## Controlled experiment

Pinned source prototype bc69da6875481dc371e307dbfd858aba460deb31.
Use the same archived src/package-lock and CPU Rapier backend as the
preceding rocker receipt. Copy scripts into an isolated checkout root;
run node mass-sensitivity.mjs and node mass-negative.mjs. The scripts
modify only the two collider mass fractions and total rocker mass in a
test-side circuit body view. The original geometry, local port observer,
gravity, solver, marble, starting positions and semantic model remain
unchanged. They use actual simulated hinge rotation, settled exit pose
within 0.01 rad of the stop, and observed ball crossing. Reentry moves the
marble only; no state reset.

| Mass (g) | Fraction at divider | passed / planned | mean model seconds |
|---:|---:|---:|---:|
| 1 | 0.8 (original) | 24/24 | 0.739 |
| 1 | 0.21739 | 24/24 | 0.748 |
| 2 | 0.8 | 24/24 | 0.748 |
| 4 | 0.8 | 24/24 | 0.771 |
| 4 | 0.21739 | 24/24 | 0.792 |
| 24.288 | 0.21739 | 24/24 | 0.953 |

Each of the six variants used both initial poses, three inlet offsets
(0, ±2 mm), four consecutive releases per condition. All 144 completed,
with no hidden correction. Two separate diagnostics stopped on timeout
for both starting poses: locked hinge (0/2, two planned reentries not
executed), very heavy 250 g at original mass allocation (0/2, two
planned reentries not executed). These are negative controls, not a
claimed maximum mass or physical performance envelope.

## Decision

Mass allocation and total mass are real modeling assumptions. Their
effects are visible in time and the negative controls. A candidate using
a much heavier uniform collider-mass allocation can still alternate
in the nominal simulation without changing any geometry. That is a
useful direction for fabrication, not a qualified material, measured
time, or a substitute for the physical pin, bearing friction, clearances,
material strength, actual mass/inertia and capture tests. Do not
order a part, claim stock VTech, or state that a real prototype is built.
