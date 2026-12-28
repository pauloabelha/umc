# One wheel after the join

Open **One-Bit Loop**. Select **B** or **C**, then choose **Run** once. The retained pose alternates on successive returns. Change the initial bit to exchange the first and second exits. **Disconnect** removes the descending rail in both views. The two simulations start from the same installation. In the contact model a lost ball can roll freely until escape or timeout.

The old [reference installation](../loop/README.md) puts three short powered wheels on each arm. The new [candidate](assembly.mjs) joins the arms at the same height, then uses a single larger wheel. Sharing and lift height are separate changes. Three of the old wheels each gained 60 mm. The new wheel gains 180 mm. Merely merging the two arms would still leave three old wheels.

## What can be eliminated?

A socket accepts any finite collection of identified B and C marbles. The [stepper](../../../../../src/assembly.js) also records held and pending marbles. Some arrivals need an explicit order. The following optimization concerns a narrower use of those sockets.

Admit one traveller at a time. Keep its identity, type, each stateful contact, the selected outlet, the next inlet or external exit, and the retained store. Hide the travel time between those observations. A declared transport must preserve the traveller on every input and retain no state. A finite path of such components acts as the identity on the marble. For two returns with the same destination we can merge first and share the remaining transport. Different destinations cannot be identified. If a later decision needs to know the operation, it must already be represented in state or in the carrier.

The [optimizer](../../../../../src/optimizer.js) resolves port aliases, checks both materials on every declared input, follows each route to its next checkpoint and builds a new executable component. It rejects unobserved circulation and compares the resulting destination tables. A declaration is a premise about the whole transition function. The finite probes alone cannot establish independence from arbitrary token IDs. The [Lean laws](../audit/Transport.lean) quantify over identities and repeated visits. A [separate extractor](../audit/transport.mjs) checks both installed loops and generates their proof instances from the observed contact tables. The physics solver and JavaScript engine are outside that proof.

For a target inlet, let a source require a rise of d levels. Each lift adds g levels and passive leaves can only lose height. At least ceil(max(0,d)/g) lifts lie on this path. With unconstrained level joins and a one-level drop available, merge the deepest sources first. Share the next lift, descend to meet the next tier and repeat. For each distinct target, this achieves the largest of those lower bounds among its sources. The model permits arbitrary horizontal reach and only acyclic transport between checkpoints. It minimizes powered stages under these assumptions. It does not optimize footprint, energy, transit time or the number of mounting blocks. An unavailable exact descent rejects that plan.

## The kit adapter

Dimensions use **width × depth × height**. The width here follows the rail. A span counts free cells between two mounting cubes. The nominal reservation includes both socket levels. The actual collision shell can require more cells. The [drop catalogue](drops.mjs) permits only fixed slope leaves.

| Leaf | Nominal free-cell reservation | Descent | Mounting evidence |
| --- | --- | --- | --- |
| T-06 | 1 × 1 × 1 | 0 | 5194, 1-2 and 5423, 3-6 |
| T-07 | 2 × 1 × 1 | 0 | 5423, 3-6, C2 to C5 |
| T-08 | 1 × 1 × 2 | 1 | 5194, 1-2, B2 to D2 |
| T-15 | 3 × 1 × 3 | 2 | 5194, 3-4 through 3-9, D5 to H5 |
| T-12 | 4 × 1 × 6 | 5 | 5423, D8 built in 3-5, 3-13, 3-14 and 3-20 to D3 built in 3-6 |

These are estimates from the [5194](../../../../../references/vtech/super-action-5194-build.pdf) and [5423](../../../../../references/vtech/ultimate-xl100e-build.pdf) assembly grids. The latter's steps 2-2, 2-7 and 2-10 put the M-09 approach at level two and discharge at five. A two-cell straight is visible. A two-cell descending stock rail remains unconfirmed. The 4 × 3 × 3 M-08 reservation is a design input. The two-level loss in this trial runs from the funnel's side lip to a rocker outlet. The rocker neck alone loses 93.6 mm. Neither is a measured socket offset on the toy.

| Board | Installed lifts | Algebraic plan | Scope |
| --- | ---: | ---: | --- |
| Loop | 1 | 1 | Observe re-entry at the wheel. The original short wheel and ramp remain installed. |
| One-Bit Loop | 6 originally | 1 | Both arms share a level Y, a three-level lift and a T-08. One-wheel candidate installed. |
| Two-bit counter | 13 | 2 | A carry enters B. B's exits need four levels and A's short return needs two. They can share the final stage. Placement, approach velocity and clearance still open. |

[The adapter](../library/optimize.mjs) checks the actual one-wheel return against the plan before installation. Physical cuts are applied afterwards. Other chapters keep their verified installations. INC and DEC retain their rocker identities. A bare Bit has no internal wires. A barrel may discharge two marbles. A shared room may have a returning B while C moves. Those mechanisms stay opaque. In registers and programs only the links between complete rooms are reduced. The test compares both stored and working bits at the boundary with the independent execution. A topology-only reduction makes no claim about vertical feasibility.

## Evidence and limits

- [Full fixture and screen](protocol.md) and [raw trials](receipts.jsonl.gz). Eighteen worlds completed 36 screening laps. Twelve held-out worlds completed 64 laps. All 14 semantic cuts and 15 physical failures were detected. Thirteen transport and state leaves, 38 colored unit cubes and eight passive mounting seats make 59 instances. The simulator uses gravity, the original hinged rocker and a continuously driven wheel. It does not reset the pose between laps.
- [Wheel design](wheel-protocol.md) and [isolated trials](wheel-receipts.jsonl.gz). The larger eight-pocket rotor, level Y, trimmed end walls, bowl rim and seats are custom hypotheses. The 60 mm pitch, friction, 21.6 mm diameter and 2 g or 4 g masses are trial assumptions. Check real socket datums, rotor radius and torque, clearance, rolling losses and stability. The last straight has only a 30 × 5 mm supporting contact. All hardware claims remain open.
- [All 26 chapter results](../library/optimization.jsonl.gz). Sorted JSON Lines include the destination signature digest, per-contact traces or actual exits and round counts, and for programs and registers the final pose vector as base64 bytes in room order. The optimizer uses no program for a direct circuit. The DECJZ problem reuses the original DEC experiment.

Run from the booklet directory with Node 24 and Lean 4.24.0.

```bash
node audit/transport.mjs
node compact/verify.mjs --replay
node library/test-optimizer.mjs --all | LC_ALL=C sort | cmp - <(gzip -dc library/optimization.jsonl.gz)
```
