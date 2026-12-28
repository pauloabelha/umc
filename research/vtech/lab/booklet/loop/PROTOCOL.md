# Loop screening plan

Use the photographed M-08 identity and the unmodified rocker, cheek and receiver parameters from [dynamics](../m08/dynamics.mjs). Restore height using the modeled M-09 wheel and [tandem joint](../../../../shared-toggle/counter-second-ferry-wide/tandem.mjs). Never move a marble or adjust a motor after release. Both branches start at 1.99 cells and three lifts reach 4.97735 cells after two joint losses. Two reach only 3.984 cells, below even the ripple bowl's 4.28-cell lip. Each branch has its own three stages so no new collector is needed. One cell is 60 mm.

## Screen

Development probes at one bend radius (1.5 cells) found that the existing ripple bowl (4.28-cell lip) let both marbles escape after the first circuit. Taller variants at 4.60 and 4.80 admitted further passes from pose 0. These probes inform the grid. They are not validation.

The lower comparison lip is 4.28. The upper bound is 4.80 so there is at least 0.17 cell of descent left in the ramp. Vary only the bowl's lip elevation and bend radius. Hold the neck exit at 3.55, aperture radius at 0.22 and rim radius at 1.00, as in the ripple candidate. Vary bend between 1.30 and 1.70 cells around the midpoint 1.5 of the repository's 1 and 2 cell quarter-turn examples. The minimum provides 2.60 cells between the upper return and last lift axes, exceeding one wheel radius plus one half track. Derive the connecting ramp and final straight from these choices so mating is exact. This is a model envelope, not measured tolerance.

Test the product of four heights (4.28, 4.50, 4.65, 4.80) and three radii (1.30, 1.50, 1.70) for two full laps per initial bit. Candidate 4.65 and 1.50 must belong to a contiguous passing rectangle spanning at least two heights and two radii, including at least one neighbor on each parameter axis. Report all attempts. Hold this geometry fixed for the validation below, regardless of the screen outcome.

## Acceptance

Record oriented aperture crossings in order. A lap requires an observed A exit, all the outlet's stack and track crossings, and a downward passage through the neck of the same funnel. At that instant require the outgoing branch to equal the observed bit, alternation, a hinge within 0.03 rad of a stop and angular speed below 0.15 rad/s. Allow up to 30 seconds per lap (three 8 s full rotor periods plus 6 s rolling and settling). Failure to cross, escape or an incorrect result counts as failure. No state replacement, respawn, or timing control.

Validate at both initial poses. Use eight laps at the center, four at each of two held-out compound perturbations. They use (+0.025, −0.025) and (−0.025, +0.025) cell entry offsets from the M-08 test envelope, and 0.25 s and 0.75 s release delays relative to the one-second pocket spacing. Check a second integration resolution with both starting poses and two laps at 1200 Hz. Record misses as well as successes. A passing candidate still needs a physical build.

For each directed connection cut the route and start a marble using it. Record semantic disconnection and independent physical loss or timeout. A physical break removes a real segment and its collision surfaces. Adjacent breaks may remove the same piece. A marble jumping across a gap is not evidence that the piece was indispensable.

### Instrumentation correction before the grid

The first two center runs [failed the original readiness test](receipts/neck-overlap.jsonl). The exit plane at 3.55 cannot test **pre-impact** readiness. The upper corner of the fin reaches 3.05 + 0.42 cos(0.4) + 0.033 sin(0.4) ≈ 3.45. With a 0.18-radius marble the next impact can start at center height 3.63. The initial drop alone falsifies this test (spin +4.26 or −4.44 rad/s at the first 3.55 crossing before any lap).

For the grid and validation, measure the unchanged mechanical rest thresholds at the **entrance** to the 0.10-cell neck (3.65), before possible fin contact. Require a downward crossing within the bore and retain the same bit through the outlet at 3.55. Count laps only at 3.55, recording both sets of angle and spin data. Also require that the previous exit was ready. The distinction matters for all configurations, including the initial release.

## Two-bit counter

Use the existing INC placement and M-08 transfer. A.right goes to the low branch. A.left feeds B through its own 4.28-cell bowl. A sits 2.15 cells higher. The two B outlets each need five actual M-09s to reach 6.80 cells. The 3 + 5 + 5 construction extends the tested tandem by one stage on each high branch. Neither those extra stages nor the assembly are manufacturer-certified. Initial development probes at 4.65 / 1.50 showed rocker changes on all three paths.

Screen heights 4.50, 4.65, 4.80 and radii 1.40, 1.50, 1.60. The higher lower-bound radius leaves a positive length after bending from the inside high outlet. Fix the low lead at 1.7 cells. For each geometry test one lap on every distinct path (words 0, 1, 3). Require the center plus a passing 2 × 2 or larger rectangle. Freeze the center regardless of outcome. Apply both existing neck checks. Allow 48 s per lap (5 × 8 s plus 8 s margin). At every completed return, read the two actual poses and require the correct A and, when applicable, B exits, rest after each rocker, and unchanged B on the low-only path.

Validate eight center laps from each of the four initial words. Validate four laps from word 0 at each of the two held-out release perturbations used above, and four from 0 at 1200 Hz. For each wire, cut the semantic connection in isolation. Physically remove each traversed part and check the outcome on an affected input. Preserve all failures and any gap-crossing counterexamples.
