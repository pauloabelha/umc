# Two meetings at the same barrel

[Illustrated proof](Two-Meetings.pdf) · [Lean](../universality/OneBarrelBatch.lean) · [Replay log](results.txt) · [Stock evidence](../STOCK.md)

**What has been proved.** Given the component laws below, one fixed,
extensible line of rooms simulates any deterministic binary Turing
machine on finite input. A finite inscription selects the program and
input. The control marble reaches the halt port exactly when the source
halts, with the correct decoded result. A second construction compiles
the program into the wiring. Both results are in Lean.

**What remains open.** Can unmodified VTech pieces realize those laws
and their connections? The drawings suggest two experiments. Neither
the proofs nor the replays establish how the pieces behave on a table.

## The switch

The observed green lever has one entrance. If the previous marble
went left, the next flips it to the right and goes right. Write the
bit as the **next** exit, with left equal to zero. Two paths must be
able to change this one bit. Only one of them should report its value.

| Request | Control enters | Control exits | New bit |
| --- | --- | --- | --- |
| S | Data lever D | Left or right according to the old bit | Complement |
| T | Barrel B | Through, independent of the old bit | Complement |

There is one travelling control marble for the whole board. Each
room has its own ordinary helper marble. The proposed control is a
metal-core MagiTech marble. Every lever has one centered feed. The
rules use no timing test, speed test or lateral offset.

| Part | First route | Second route |
| --- | --- | --- |
| Barrel B | Hold every proper subload | Release the entire load to X and reset |
| Sorter X | Control to C | Helper to H via the selector if present |
| Control lever C | Left to B | Right to the through exit |
| Helper lever H | Left to D | Right to B |
| Data lever D | Left to sorter L | Right to sorter R |
| Sorter L | Control to exit 0 | Helper to B |
| Sorter R | Control to exit 1 | Helper to B |

Initially C and H will send left and the helper waits in B. S takes
the short path. On T, the control and helper meet twice.

1. **First release.** C returns the control to B. H sends the helper
   through D. Whichever way D turns, the arm sorter returns the helper
   to B. The barrel cannot release the control again until D has turned.
2. **Second release.** C sends the control out. H sends the helper
   home. Each phase lever turns twice, so each recovers its starting
   orientation when its marble passes it the second time.

The control can leave **before H has turned a second time**. At its
exit the helper may be at X, at H, or home in B. In the first two
cases H still owes a right turn. An immediate S cannot meet the
returning helper at D. An immediate T has to wait for it at B.
The two data values and these three return stages give six checkpoints.
The proof stores them across calls.

## When two marbles are too light

Choose a positive number of local helpers $m$. For each possible load
of $p$ controls and $h$ helpers, where $0 ≤ p ≤ 1$ and $0 ≤ h ≤ m$,
the barrel must tip exactly when $p=1$ and $h=m$. Complete discharge,
automatic recovery, lossless transport, retained lever settings and
finite delivery of enabled contacts are part of the device model.
The sorters must send each marble down its own route even in a burst.

If loads add as positive integers with helper weight $w$, control
weight $W$ and threshold $K$, then $w ≤ W < K$ suffices. Choose
$m = ⌈(K-W)/w⌉$. Removing even the lightest marble from the full
load puts it below threshold. An empirical release table can also
satisfy the law. We have no measurement establishing either model for M-18.

**How to select one helper.** Put a chain of ordinary levers between
X and H. Write $m-1$ in binary, most significant digit first. For
$m=1$ the chain is empty. Otherwise each lever starts by sending left.
A right turn carries to the next lever, or to H at the end. A left
turn on a 1 returns to B. A left turn on a 0 returns to the start of
the chain. With three helpers the digits are 10. Four visits to the
first lever lead in order to B, back to the start, B and H.

Appending a digit $d$ replaces the final carry of the preceding chain
by its new left route, then repeats its cycle to generate the new
carry. The number of returns to B therefore changes from $a$ to
$2a+d$. Overlapping visits also work. Contacts at distinct levers
commute, and helpers at a common lever are interchangeable. Lean proves
termination for every contact order. Exactly one helper reaches H,
after the chain has reset and all other helpers are committed to B.

This costs **one barrel, three sorters, three levers plus one per binary
digit of $m-1$, and $m$ helpers per site**. Tracks, merges, supports,
crossings and lifts are extra. A finite board with $N$ sites uses
$1+Nm$ marbles. The previous [two-barrel design](../relay/README.md)
trades fewer levers for an additional barrel and sorter.

## Reading the proof

All results below are in the [universality project](../universality/README.md).
The namespace for the room is `MarbleRelay.OneBarrel`.

| File | What to check |
| --- | --- |
| [OneBarrel.lean](../universality/OneBarrel.lean) | `direction` relates tilt to next exit. `relay` follows every priority order through the first control exit in at most 14 contracted events. |
| [Selector.lean](../universality/Selector.lean) and [SelectorFlow.lean](../universality/SelectorFlow.lean) | `select_one`, `all_orders` and `selection_last` establish the carry construction, termination and restoration. |
| [OneBarrelBatch.lean](../universality/OneBarrelBatch.lean) | `Group.finish` checks the selector. `event_eq` checks the load stream and selector output. `works`, `universal` and `additive` cover arbitrary positive batch sizes with the specified law. |
| [OneBarrelNetwork.lean](../universality/OneBarrelNetwork.lean) | `project` recovers the position and all data bits after every call. `transfer`, `finite_universal` and `direct` lift that result to the two compilers. |
| [OneBarrelCapacity.lean](../universality/OneBarrelCapacity.lean) | `capacity` fits each finite prefix in a strip chosen before the schedule. `terminal` distinguishes halt, left overflow and right overflow. `pair_direct` checks the direct compiler separately. |
| [Deps.lean](../universality/Deps.lean) | Checks the compiled dependencies of the runner and the proofs, including independence of the direct construction from the seven-state graph. |

For a batch, the network records the pending selector segment as one
stage until the selected helper emerges. Each fill is checked against a
stream of individual arrivals, including all proper prefixes. The bound
of 14 counts these contracted events. It does not bound the number of
individual contacts or the elapsed time. The expanded replay below
retains the individual positions as a separate check.

The fixed interpreter follows the Cocke–Minsky tag simulation and
Minsky's seven-state machine. Its output is read relative to the final
head. The direct compiler preserves the absolute head, control and tape.
For $n$ moves of the seven-state table a sufficiently wide board uses
between $n$ and $1500n$ room calls. Any wider board also works. The
unbounded result requires extensible storage.

## Could the barrel replace the magnetic sorters?

[Balance.lean](../universality/Balance.lean) proves a limitation. Suppose
each part of a finite room has a fixed sequence of destinations indexed
by departure number. Ordinary alternators qualify. So does a barrel
with one spout, even if it can hold marbles and change their departure
times or order arbitrarily. Count every marble, including those in transit.

Compare two runs with the same initial inventory, orientations and
number of injections at each input. Cancel common departure prefixes
at each part. By conservation the excess at one exit is bounded by
the inventory remaining inside in the second run (`SingleSpout.excess`).
Start at zero. Each ST pair sends one control left. Each TS pair sends
none. Both restore the data bit. With at most $h$ marbles left inside,
$h+1$ pairs contradict the bound (`SingleSpout.no_shared`).

This rules out that class of finite rooms for our reusable interface
with no stray exits. A part that can choose the destination according
to material escapes the bound. The theorem does not require magnetism
in every possible machine, or exclude other computational encodings.

## Decisive stock tests

Use unmodified parts and normal joints. Record every failure. The
[earlier test plan](../relay/README.md#stock-experiments-in-order)
links the drawings and gives their file hashes.

1. **M-18.** The [5296 build](https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4)
   locates the barrel. [VTech's challenge](https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges)
   asks the player to measure the tipping count. Start with one helper.
   Check that either marble alone waits, then try both orders and two
   successive automatic releases. For larger batches put the control
   in every position, including last, and pause after each arrival.
   Check helper-only loads too. Any early tip, retained marble, missed
   release or required touch rejects that configuration.
2. **M-56.** The [Dino FAQ](https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set)
   describes magnetic pickup. [5716 build 6](https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=13)
   shows T-14 beneath the cable. From the same T-04 feed, does an
   ordinary marble continue independently at H7 while a metal one
   crosses to F7? Repeat with actual mixed discharges. A dropped ball,
   missed pickup, merged outputs or manual carriage reset fails this test.
3. **Lever and return.** Check the observed alternation with both
   materials in both orders. Close the lifts and merges. From the same
   initial tilt compare ST and TS, then TT and TTS without touching
   any helper. Require the original control at the correct output,
   every helper accounted for, and successful immediate reuse. A
   repeatable layout with legal connections to adjacent sites is still
   needed. These are proposed tests, with no physical trials claimed.

## Reproduce

Use Lean 4.24.0, Python 3.9 or later and Bash. From this directory run

```sh
./check.sh
cd ../universality
python3 verify.py --jobs 3 --examples
```

The [results](results.txt) and [proof log](../universality/verification.log)
cover different checks.

* [Trace.lean](Trace.lean) and [replay.py](replay.py) agree on all 560
  single-helper histories from 12 starts. Dynamic programming counts
  442,981,040 four-call histories with immediate reuse. Five deliberate
  faults give the counterexamples in the log.
* [many.py](many.py) exhausts the expanded room graphs for 1 through 12
  helpers, including partial returns and barrel arrivals. It checks
  336,414 states and 1,116,142 edges. At every size a release one helper
  short permits an incorrect through exit.
* [DirectDemo.lean](DirectDemo.lean) evaluates both writers under three
  schedules and reads back tapes 10 and 11.
* [line.py](line.py) tabulates room histories, keeps each site's pending
  return between visits and follows the serialized seven-state wiring.
  Five finite examples match the reference terminal records over
  216,172,628 room calls. The event totals sum the selected path lengths.

To typeset the note, use ReportLab 4.4.10, set `UMC_FONTS` to the folder
containing the Lora, Lato and DM Mono fonts listed in [note.py](note.py),
then run `python3 note.py`.
