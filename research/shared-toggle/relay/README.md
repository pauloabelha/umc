# After Left Comes Right

[Illustrated note (PDF)](After-Left-Comes-Right.pdf) · [Lean](../universality/BatchRelay.lean) · [Verification log](../universality/verification.log) · [VTech evidence](../STOCK.md)

**Conditional result.** A single-inlet alternating lever, two tipping barrels
and four material sorters suffice for a shared bit, given reliable fixed
transport. The same control marble travels through the machine. Each site
also owns one or more helper marbles of the other material. This changes
the marble budget of the [original UMC](../universality/README.md).
The VTech parts and their connections still need physical tests.

## Which marble visits the lever?

[The observed lever](../../../USEFUL-ITEMS.md#t-gate-observation-record)
has one entrance and two exits. If the previous marble went left, the
lever points left. The next marble flips it right and follows it right.
Reverse left and right for the next passage. All visitors count.
The logical bit names the *next* exit, opposite the resting tilt.

A shared switch must respond to two requests. **S** asks which way the
lever will send the marble. **T** asks for a flip with a separate,
predictable exit. In both cases a marble goes through the very same
mouth. The two requests differ in **which marble makes the visit**.

| Request | What happens | Where the control exits |
| --- | --- | --- |
| S | The control enters the lever. A sorter on the selected arm passes it out. | Left or right, following the new tilt |
| T | The control joins its helper in A. They tip A. The control goes to B while the helper flips the lever. Both arms deliver the helper to B. Their combined arrival tips B. | Through, after the flip |

The helper returns from B to A. It may still be returning when the next
request arrives. Another S can proceed immediately. Another T can only
release A once all helpers are back. There is no minimum delay between calls
in the event model. No part measures speed or offset.

### Fixed wiring for one helper

| Site | Control marble | Helper marble |
| --- | --- | --- |
| Entrance S | Lever mouth | Never enters from outside |
| Entrance T | Barrel A | Never enters from outside |
| Sorter after A | Barrel B | Lever mouth |
| Sorter on left arm | Left exit | Barrel B |
| Sorter on right arm | Right exit | Barrel B |
| Sorter after B | Through exit | Barrel A |

Start with the last exit left. S followed by T sends the control right,
then through. T followed by S sends it through, then left. The final lever
position is the same in both experiments. The counts of control exits
differ. This is exactly the distinction that [independent alternators
cannot produce](../STOCK.md#why-more-independent-alternators-cannot-solve-this-particular-problem).
Here the helper and control take different routes after leaving the same
arm, and a barrel waits for the complete group. Both mechanisms matter.

## What if two marbles are too few?

Choose a positive number *m* of helpers so each barrel holds **every
proper subload** of the control and those helpers but releases the whole
group. If release depends on additive integer loads, the control is at
least as heavy as one helper, and the control alone falls below threshold,
the least such *m* works for identical barrels. The proof also accepts
different release laws for A and B if this same table holds. Actual tipping
may depend on impact, entry order or position within the barrel.

Write $m=2^r q$ with $q$ odd. Between the helper exit of A's sorter and
the lever, put $r$ ordinary alternating levers in sequence. At each one,
left goes directly to B and right continues. Every distributor sees an
even count and returns to its initial tilt. Exactly $q$ helpers reach the
data lever. Its two arm sorters send every helper to B. B releases only
when the last helper and the control have both arrived.

| Helpers | Distribution | Data flips | Extra levers |
| ---: | --- | ---: | ---: |
| 1 | Direct | 1 | 0 |
| 2 | 2 → 1 | 1 | 1 |
| 3 | Direct | 3 | 0 |
| 4 | 4 → 2 → 1 | 1 | 2 |
| 6 | 6 → 3 | 3 | 1 |

One site therefore uses $1+r$ ordinary levers, two tipping barrels, four
sorters and $m$ resident helpers. All sites share one travelling control.
The counts exclude merges, tracks, supports, lifts and crossings. A finite
board with $N$ sites would need $1+Nm$ marbles. The unbounded model uses
a repeating background of initialized sites.

## The proof and its limits

1. [Relay.lean](../universality/Relay.lean) implements the post-flip rule,
   both barrels, the four sorters and pending returns. In each event the
   pair tips a full barrel or one enabled marble moves. Every priority
   sequence reaches the correct first control exit within nine local
   events, including a possible return from a previous call. The four
   reported local lemmas have no axiom dependencies.
2. [RelayNetwork.lean](../universality/RelayNetwork.lean) proves equality
   of position and the complete logical store after every number of calls.
   The schedule may vary on every visit. The fixed interpreter transfers
   halting, divergence and decoded output. The finite-board result
   distinguishes overflow from halt. The direct compiler recovers
   absolute head, state and tape.
3. [BatchSize.lean](../universality/BatchSize.lean) proves the load and
   parity arguments. [Distribution.lean](../universality/Distribution.lean)
   proves the exact correspondence between following each helper and
   counting visits to each distributor.
4. [BatchRelay.lean](../universality/BatchRelay.lean) checks every prefix
   of both barrel loads. It permits any order of the complete group at
   A, after A's sorter and at B. The model assumes lossless delivery of
   those streams. It follows each sorted helper through its lever path.
   The proof restores the auxiliary bank and equates every finite run
   with a run of the two-marble relay. A pending flag records whether any
   helper is still returning. `MarbleRelay.Batch.universal` states the
   fixed-interpreter theorem with the batch wiring.

These are discrete event and stream models. They assume clean separation
of successive marbles, reliable material sorting, retained lever states,
automatic mechanical reset and finite travel. The nine-event bound applies
only to one helper. Global steps count completed calls. No continuous
trajectory, board embedding or stock layout has been verified. A single
finite board has finite capacity.

## Stock experiments, in order

**1. Check the two kinds of marble.** VTech's [Dino Adventure FAQ](https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set)
identifies five of the ten marbles as metallic. The magnetic zipline and
magnetic tower work only with MagiTech marbles. The [UK product page](https://www.vtech.co.uk/product/detail/21179/Marble_Rush_Magnetic_Dino_Adventure)
calls them Mega Marbles. Try metal as control and ordinary as helper.
Confirm that both actually flip the user's green lever, exit on the new
side and leave it latched until the next arrival. Try both initial tilts
and the four ordered material pairs.

**2. Measure the barrel.** In [set 5296, Level 1, p. 4, step 1-3](https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4),
the green fill-and-tip barrel is M-18. VTech's [first challenge](https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges)
asks how many balls trip it. Use the unaltered build only. M-18 has a
separate role here from the single-mouth T lever. Find the smallest
working helper count in each barrel. Test every smaller load with and
without the control, every position of the control in the arrival order,
and the full load. Require complete discharge and automatic reset. If
one metal marble alone tips the barrel, this assignment fails.

**3. Test the sorter before multiplying it by four.** In [5716,
configuration 6](https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=13),
compare p. 13 step 3-12 with p. 15 step 3-14. A yellow T-14 runs
between H7 and I7 beneath the near end of the M-56 zipline. The cable
runs from the B-05 at I7 toward the B-02 at F7. Try the same T-04
feed for both materials. Does the ordinary marble reach the T-14 at H7
while the metal one crosses to F7? The grid suggests this test.
The drawing gives no guarantee of the trajectories. [Configuration 7,
p. 3, step 3-2](https://www.marblerush.com/assets/images/mr/FRfre/items/96902104-890f-4ddf-b285-6e5ce8a8a2b4/mQ3PMSe82XETlZlx16CLBt5HlFiFTqwzKwPvbKLf.pdf#page=3)
shows a continuation from a cable end. Establish two independent usable
destinations in one legal assembly. Include consecutive mixed releases
from the barrel. A missed pickup, jam, manual reset or rejoined output
fails the proposed sorter.

**4. Close the paths.** Keep normal snap connections throughout. Check
merges, lifts for each material, automatic return, clearance and time
for each mechanism to recover. Start each order from the same tilt,
then compare S S with S T S and run repeated T calls without touching
the helpers. Remove B as a negative control in the event replay.
Record every trial, including spills and stalls. A connected, repeatable
site and a way to tile it are still required.

### Reproduce

With Lean 4.24.0 and Python 3.9 or later on PATH, from this directory run

```sh
python3 replay.py
cd ../universality
lake build
python3 verify.py --jobs 3 --examples
```

[Trace.lean](Trace.lean) exports each different first-exit history once
and checks it against the executable evaluator. [replay.py](replay.py)
independently generates the transition graph for one helper. Both agree
on 40 histories from eight starting cases. Chaining those histories
without resetting the helper gives 38,804 four-call histories over 16
request words and four initial states. Bypassing B admits a three-event
through exit before the flip. These counts describe logical executions.

To regenerate the illustrated note, run `python3 note.py` from this
directory with ReportLab installed. Set `UMC_FONTS` to the directory
containing the Lora, Lato and DM Mono font files listed in the script.

### Build sheets consulted

| VTech PDF | SHA-256 |
| --- | --- |
| 5296 US level 1 | `45a0c9803e09914973b1387efd8f0367481cffd1d3484e620b4c48ebabeb4a08` |
| 5716 FR configuration 6 | `209c9db1c829e0b93926b111990f88f7eb9bfcf6d2f15c59714a958ca4e5b0b6` |
| 5716 FR configuration 7 | `52847e6e7ec23d14f0bd4b08b11ce49d61497134e5da02bae5614833d09dffee` |
