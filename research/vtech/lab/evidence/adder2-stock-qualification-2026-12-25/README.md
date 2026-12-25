# L0 qualification dossier — two-bit adder

**Status:** exact placed semantic model. Stock-part identity, fitted geometry,
continuous clearance, physical support, and rolling reliability remain open.
No hardware trial has been performed. The model is not a commercial-kit
assembly certificate. No changes to the existing proof, circuit or viewer.

## 1. Freeze the working object

- The plan is `../../collector-adder2-plan.json`, SHA-256
  `f038f4fda48eba7e43f595ba9295568ee3cfa22f2a901b5cc75bc61291b469bb`.
- The active model has 208 leaves and 211 exact model frame mates. 160/160
  repeated deterministic semantic executions were recorded previously.
- A local source pattern is not a stock-part measurement. An explicit
  connection requires either a measured mechanical joint or a separately
  verified gravity capture from a bounded departure envelope into a receiver;
  the latter is not an arbitrary horizontal connection at the lip.
- The current model contains 21 unresolved connection edges: 13 incident to
  one of five unidentified retained toggles and eight collector approaches.
  The other 190 have illustrated family adjacency, not measured fit. Every
  part family still needs geometry and rolling qualification.

## 2. New executable coverage and counterfactual audit

Run from repository root:

```sh
node research/vtech/lab/audit-adder2-local-obligations.mjs > /tmp/adder2-qualification.json
gzip -dc research/vtech/lab/evidence/adder2-stock-qualification-2026-12-25/local-obligations.json.gz | cmp - /tmp/adder2-qualification.json
```

The audit steps the production BoundAssembly/Circuit and records each
actual local state, output and successor. It never generates a different
placement for each input. Arithmetic is checked only by the test oracle.
It also counts transitions, maps each open geometry edge to an observed
traversal, and exhausts all 65,535 nonempty subsets of the 16 input pairs.

**Important result:** either **1+3** or **3+3** alone traverses all 211
connected model edges and exercises all nine reachable (toggle, retained
state) rules, covering 220 obligations in 407 leaf visits. The final
results are 4 and 6, respectively. Choose 3+3 for an initial full-layout
smoke trial. This is coverage, not arithmetic correctness for every input
or physical repeatability. It cannot exercise the unreachable S2=1
overflow transition, the unused collector feeds or the terminal fault
catcher; those need dedicated local tests.

The executable test separately injects a persistent single-rule fault
for each reachable state: suppress its retained write or take the wrong
exit, on the real Circuit.pass result. 18 reachable faults, 180 affected
input/fault combinations, and 180/180 detected when comparing **both**
terminal behavior and all five retained bits. For 156/180 there is an
incorrect sum or fault exit; 24/180 are detectable only by retained-state
comparison. Seventeen of eighteen fault types can be detected externally.
The remaining type, suppressing B1=0's final write, usually makes an
ordinary successful-looking halt; for example 0+0 still returns 0 after
three visits, but B1 wrongly remains 0 instead of 1. A correct final sum
cannot certify the local mechanism. No claim is made about random
physical failure rates, hidden mechanical state or arbitrary faults.

## 3. Stock identity before optimizing routes

The key function is not merely to split a track; it is the deterministic
stateful law

| settled state before | output | settled state after |
|---|---|---|
| 0 | L | 1 |
| 1 | R | 0 |

Both isolated traversals must be valid, and the settled state must remain
observable after the marble leaves; after any admissible idle interval,
the next traversal must obey the same law. No human touches the mechanism
between calls.

### Candidate evidence (checked 25 Dec 2026)

1. **Orange M-04 splitter.** VTech's
   [Spiral Starter Random Challenge](https://www.vtechkids.com/marblerush/spiral-starter-set-challenges)
   describes the orange teeter-totter as intentionally unpredictable and
   shows how tilting the base biases its output. The accompanying
   [Level 1 build guide](https://www.vtechkids.com/assets/images/default/brands/marblerush/5036_web_manual_level-1.pdf),
   PDF pages 4–5 (steps 1-3, 1-4), identifies the orange M-04 and illustrates
   its two tracks. This is useful negative evidence against identifying a
   generic stock splitter with the mathematical toggle. The manufacturer
   does not promise alternating retained routing. No physical counterexample
   has been recorded in our lab, so this is not a universal impossibility result.
2. **Green M-05 flag.** The
   [Corkscrew Rush manual](https://www.vtechkids.com/assets/data/products/%7B8C934D64-97DE-466C-B39A-F40339B5AE61%7D/manuals/519400_Marble_Rush_Corkscrew_Rush_Set_IM.pdf#page=6)
   identifies the green mechanism as a flag assembly. Its appearance
   cannot establish a two-outlet flip law. The reported green T lever
   remains unidentified; do not relabel it as M-05.
3. **Space Magnetic XL300E rocket diverter.** The
   [German operating manual, p. 10](https://www.vtech.de/assets/82370cbe-d60c-483a-80f2-a3e36bfda20b/Marble%20Rush%20-%20Space%20Magnetic%20Set%20XL300%20E%20559804.pdf#page=10)
   specifies manual direction selection or unpredictable neutral routing.
   It does not document self-alternation. Not an accepted replacement.
4. **M-18 barrel / Tip & Swirl**: the
   [manufacturer's gravity challenge](https://www.vtechkids.com/marblerush/tip-and-swirl-set-challenges)
   documents fill-then-tip behavior and dependence on object mass. That
   is a distinct candidate synchronization component, not the two-output,
   immediately reusable toggle; the paper's one-barrel proof still needs
   its own measured material sorting and lever behavior. A counting barrel
   with no external helper and no exit on the first visit cannot satisfy
   the two-output immediate-return toggle contract.
5. **M03/T10 and possible alternate merge.** The 5036 Level 1 guide,
   PDF p. 7 step 1-6, documents the vertical M03/T10 stack and connected
   downstream rail. It does not document an exact two-horizontal-inlet
   socket. The [Free Fall Vertical Set](https://www.vtech.co.uk/product/detail/21413/Marble_Rush_Free_Fall_Vertical_Set)
   names a merge slide; archived 91-004704-000 build guide steps 1-6,
   2-9 and 3-3 (printed pp. 7,12,15) show T16/T17 adjacency and support,
   but no measured dual-input capture contract. Treat it as a separate
   candidate; do not insert a fictitious second port.

The archived guide pages 2–3 of 20 manuals, including several useful
illustrated inventories, and all Free Fall construction steps were
screened. This was a bounded document census, not an exhaustive
survey of all VTech kits or an observation of real part operation.

## 4. Prior mechanical evidence is not lost

The [ten-trial gate](../../TEN-TRIAL-GATE.md) remains the authority for
the separate custom collision-based examples: 300/300 prototype ladder
trials, including 10 from each TGate start, and 40/40 four-lift counter
trials. Those fixtures use custom estimated mechanics, not stock
VTech tooling or the 208-leaf adder. M56 and M18 stock-inspired physical
fixtures have recorded failures, retained separately. Do not transfer a
passing custom prototype result to either stock identity or adder geometry.

## 5. Qualification sequence (no hidden reset)

1. **Toggle**: one identified candidate, video from top/side showing the
   actual feed and both catchers. Record moulded code, stock state and
   physical port datum relative to the stud grid. First two releases
   from the same feed without touching the mechanism are the decisive
   falsifier; then ten releases starting from each pose, twenty
   successive releases without resets and controlled idle intervals.
   Measure actual trajectory, contact events, escape/jam, exit and
   settled pose. Reject first mismatch. Record all trials including
   failures, not just a successful clip.
2. **Collector**: both inlet approaches must be installed simultaneously.
   Measure outlet center, receiver lip, effective capture aperture,
   channel section, and departure positions and velocities (or bounded
   feed conditions). Ten releases per approach and twenty alternating
   releases; require exactly the same output with no lost ball or manual
   reposition. A free-flight capture is acceptable only if the entire
   bounded trajectory and clearance are checked, not because the drawing
   resembles a connector. Test actual unintended approaches as negatives.
3. **Lift and transport**: measure wheel entry/exit, housing, rising and
   falling trajectories; use only documented fitted lift-to-rail-to-lift
   assemblies, not a made-up height or diagonal shaft. Test repeated
   transfer under loaded and unloaded conditions. Account separately
   for motor energy and support. Local repeatability is not a guarantee
   of perpetual operation.
4. **Assembly**: only after the part contracts qualify, reroute, prove
   exact graph contraction and connected support, swept clearances,
   captures and physical boundary input/HALT/FAULT devices. Use the
   same fitted placement in cube, static component and semantic views.
   Initial 3+3 run (407 model visits) covers every connected edge;
   compare five retained states in addition to exit/result. Then all
   16 input pairs ten times, with no hidden reset inside a run.
   Installation and initialization before each run must be explicit.
5. **Evidence**: every measurement should attach the stock ID, calibrated
   scale and uncertainty, assembly revision, actual video/photo, local
   before/after states, release conditions and raw trial log. Distinguish
   documented family, measured geometry, isolated dynamic test,
   integrated test, and certified model correspondence. No promotion from
   one evidence class to another. The test receipt is positive only for
   semantic model coverage and counterfactuals.

The immediate blocker is obtaining evidence of a stock part implementing
the flip law, and the actual double-feed geometry. Enlarging the circuit
or improving a rendering cannot decide either. The current model and
all prior Lean proofs remain unchanged.
