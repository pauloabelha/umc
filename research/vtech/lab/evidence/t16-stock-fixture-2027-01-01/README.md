# Stock Merge candidate: VTech T-16

**Evidence:** VTech's [5193 level-one manual, PDF pp2–6](https://www.vtechtoys.com/assets/images/default/brands/marblerush/5193_web_manual_level%201-1.pdf#page=2), visually reviewed 1 Jan 2027. The same T-16 appears in step 1-1 and the finished layout on p6. This is a stock assembly reference, not a CAD model, dimensions, simulation, or proof of reliable transfer.

| Manual step | Installation | Visible plan |
|---|---|---|
| 1-1, p2 | T-16, M-07, B-02 | T-16 spans A4–C4, common exit toward M-07 at B2/B3; receiver B1 |
| 1-2, p3 | two B-01, B-05, T-05 | B-05 turn interfaces on B-01 at A3/C3; the two curved approaches meet the ends of T-16 |
| 1-3, p4 | two B-01, B-02, T-06 | upstream stacks A1/C1 with blue straight approaches |
| 1-4, p5 | two B-03 | white entrance pieces at A1/C1 |
| p6 | all above | both lateral feeds and the transverse common outlet coexist |

The diagram is a schematic redrawn from these step overlays, not the actual
plastic surfaces. The green collector has **opposing lateral inlets** and a
transverse outlet. The p6 stock build suggests a route from each B-03
entrance via T-06, the B-05 interface and T-05 into T-16, then through M-07
toward B-02. Exact flow interfaces, dimensions and elevation profiles
remain unmeasured. B-01 mounts are support, not additional logical leaves.
The diagram does not infer internal B-05 or B-02 behavior.

![T-16 stock manual topology](plan.svg)

## Why this cannot be an in-place substitution for the compact loop

The actual current compact one-bit-loop model has M-08 left and right
output ports at (-90,119.4,121.2) mm and (90,119.4,121.2) mm, both pointing
along +z. The custom Y admits those same two co-directed paths; local
input normals both point -z. Its output is on the same model height,
connected directly to the lift. These are simulated dimensions, not stock
measurements.

In the manual T-16 plan, the two inlet faces are nominally opposing. In
our left/right plan axes their outward unit normals have dot product -1,
whereas M-08's model outlet normals have dot product +1. Rigid rotation
preserves the dot product; mating both would require the two receiver
normals to equal the two negated sender normals, still dot product +1.
No rigid transform or interchange of the inlets can achieve that under
these nominal face contracts. This is a topology/orientation obstruction,
independent of the unknown pitch or exact width. The eight quarter-turn
and interchange combinations have no simultaneous match; the smallest
maximum nominal angular error is 90 degrees. The continuous nominal-axis
argument is stronger than the finite check, but neither establishes
actual manufacturing-frame tolerances.

The fixed-height compact Y also has zero model drop. The inclined
stock collection path may change the closed-loop height budget. That
requires measured T-16 and M-07 mouth heights and the actual lift
intake; the manual does not establish the net drop.

**Design consequence:** reproduce the official small coupon first.
Do not replace the custom Y with a shape that quietly retains its old
parallel inlets. A redesigned return may use real approach turns as in
the manual and re-place the lift, but that is a new assembly. There is
no claim that the stock coupon already fits M-08 or that it can close a
one-bit loop.

## Next qualification

1. Measure both T-16 lateral sockets and common outlet (positions, directions,
   rail bed elevations, clear widths, clip engagement, base/support envelope);
   likewise each T-05 and M-07 mating mouth. Capture top and side views
   of the real part or assembled coupon with scale.
2. Model the actual stock silhouette as geometry with explicit unknown
   internal profiles and separate visual and contact uncertainty. Use real
   T-05 curves and documented B-01/B-05 supports, not a coplanar Y or invisible
   funnel. Check both mouth transforms and interference.
3. Measure/replay sequential B and C deliveries from **both** entry paths,
   separately from the observed contact envelope; record landing/exit,
   ready state, stalls, drops and repeatability. Reject overlap unless a
   protocol explicitly admits it. Then test back-to-back mixed-type streams.
4. Only after the coupon works, investigate whether the return paths can
   be connected to M-08 outputs and a lift without invented offsets.

`node check.mjs /path/to/main-checkout | diff -u results.json -` uses the
actual compact assembly at Main 5dd8950b36554decbd384219e119f88974fc81d0;
the two source blob IDs are checked before import. The manually transcribed
topology is a proposed flow graph: 12 route-cut checks simply ensure
there is no bypass in that graph; they are **not** mechanics tests or
new semantic qualification of the stock kit. No physical trials were
run. The figure and plan model are intentionally separate from the existing
M-03 candidate and from the original compact Y. No change to Main, public
booklet/production, Gate 1A proof, or active physics implementation.
