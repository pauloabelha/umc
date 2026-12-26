# Universal computation in a marble run

[Sixth edition (PDF)](Two-Meetings.pdf) · [Section-by-section manuscript](Manuscript.md) · [Source](paper.typ) · [Lean](../universality/OneBarrelBatch.lean) · [Replay log](results.txt) · [Stock evidence](../STOCK.md)

**What has been proved.** Given the component laws below, one fixed,
extensible line of rooms simulates any deterministic binary Turing
machine on finite input. A finite inscription selects the program and
input. The control marble reaches the halt port exactly when the source
halts, with the correct decoded result. A second construction compiles
the program into the wiring. Both results are in Lean.

**Physical scope.** The proposed implementation with unmodified VTech
parts still requires experimental validation. The paper gives the
component laws and describes how to test them.

## A guide to the sixth edition

The proof starts from the information needed to execute one Turing
instruction. The approach track identifies the state and a lever holds
the symbol. The central problem is to bring these two facts together
when the lever has only one entrance.

| Section | Role in the proof |
| --- | --- |
| [1. Introduction, pp. 1–3](Two-Meetings.pdf#page=1) | Define universality, state the fixed-interpreter theorem and distinguish the two simulations. |
| [2. The counter, p. 4](Two-Meetings.pdf#page=4) | Use addition and subtraction to isolate the problem of sharing a lever between instructions. |
| [3. The obstruction, pp. 5–6](Two-Meetings.pdf#page=5) | Prove that fixed destination lists and bounded retained stock cannot give the required overflow count. |
| [4. The shared switch, pp. 7–10](Two-Meetings.pdf#page=7) | Construct the room, prove immediate reuse and justify replacing the physical paths by two operations. |
| [5. Direct simulation, pp. 11–14](Two-Meetings.pdf#page=11) | Build the counter, derive the return flag and compile a binary instruction table into tracks. |
| [6. The fixed interpreter, pp. 15–20](Two-Meetings.pdf#page=15) | Encode the program as data, derive the 1,666-room cell and recover the answers of the two halting programs from §1. |
| [7. Physical assumptions, pp. 21–24](Two-Meetings.pdf#page=21) | Extend the construction to larger loads and identify the experiments needed on commercial parts. |
| [Appendices, pp. 25–26](Two-Meetings.pdf#page=25) | Trace a six-call query and locate each argument in the Lean development. |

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

### The exact order and cost

A final bit cannot distinguish one flip from three. The observer
in [OneBarrel.lean](../universality/OneBarrel.lean) records every
release and every change from the data mouth to an arm. It has no
input to the transition function. One kernel certificate checks the
first exit, the new bit, the following contact sequence and its cost
together. Here $b$ is the next arm at the start of the call.

| Call | Observed sequence | Cost including return |
| --- | --- | ---: |
| S | Control turns D toward $b$ | 2 |
| T | B releases, helper turns D toward $b$, B releases | 12 |

Let $d$ be 2 at X, 1 at H and 0 at B. If the control leaves after $n$
events, then $n+d_{end}=c+d_{start}$ with $c$ from the table. For
immediate reuse, the internal terms cancel. Two consecutive T calls
can take 10 and 14 events. The helper left at X by the first call
accounts for the extra two in the second. [Fig. 10](Two-Meetings.pdf#page=10) is generated from
these histories.

## When two marbles are too light

Choose a positive number of local helpers $m$. For each possible load
of $p$ controls and $h$ helpers, where $0 ≤ p ≤ 1$ and $0 ≤ h ≤ m$,
the barrel must tip exactly when $p=1$ and $h=m$. Complete discharge,
automatic recovery, lossless transport, retained lever settings and
finite delivery of enabled contacts are part of the device model.
The sorters must send each marble down its own route even in a burst.

If the trigger depends only on the two counts and is monotone, its
table reduces to three entries. The full group must tip. Both the
helpers alone and the group missing one helper must wait. Every proper
load is contained in one of those two maximal proper loads. Without
these hypotheses the general construction still accepts the complete
release table. The three entries cannot establish monotonicity, reset,
order independence or complete discharge on the toy.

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

For $k$ levers each selector run takes exactly $2^{k+1}-1$ contacts,
including one final delivery to the selected outlet. The serial count
has one left turn per trip except the last, one right per left, and
that final delivery. The proof that enabled contacts commute preserves
the count for every order. The sharp bounds are $2m-1$ and
$\max(1,4m-5)$. The selector count and the contracted room count use
different units. See [Fig. 18](Two-Meetings.pdf#page=22).

This costs **one barrel, three sorters, three levers plus one per binary
digit of $m-1$, and $m$ helpers per site**. Tracks, merges, supports,
crossings and lifts are extra. A finite board with $N$ sites uses
$1+Nm$ marbles. The previous [two-barrel design](../relay/README.md)
trades fewer levers for an additional barrel and sorter.

## Reading the proof

The [universality project](../universality/README.md) supplies the switch
and the two simulations. The counter proof in this directory imports that
project. The namespace for the room is `MarbleRelay.OneBarrel`.

| File | What to check |
| --- | --- |
| [Counter.lean](Counter.lean) | `no_counter` rules out reliable positive overflow for fixed departure destinations and bounded inventory. `digit`, `ripple` and `count` prove the two-room digit, its arithmetic and its implementation under every schedule. |
| [OneBarrel.lean](../universality/OneBarrel.lean) | `check` and `sound` give `meetings`, the itinerary, first exit and exact cost under every priority order. `relay` projects the receipt for the network. `reuse_cost` accounts for a whole sequence. |
| [Load.lean](../universality/Load.lean) | `release` checks the prefixes of every stream. `three_loads` and `additive_exact` give separate sufficient conditions for the barrel. |
| [Selector.lean](../universality/Selector.lean) and [SelectorFlow.lean](../universality/SelectorFlow.lean) | `select_one` constructs the chain. `exact_orders`, `linear_work` and `selection_last` prove its cost and restoration. |
| [OneBarrelBatch.lean](../universality/OneBarrelBatch.lean) | `Group.finish` checks the selector. `event_eq` checks the load stream and selector output. `Group.universal` and `Group.direct` transfer both compilers to the batch construction. |
| [OneBarrelSimulation.lean](../universality/OneBarrelSimulation.lean) | `project` recovers the position and all data bits after every call. `agreement` compares devices across group sizes and schedules. |
| [OneBarrelDirect.lean](../universality/OneBarrelDirect.lean) | `pair_terminal_exact` gives the exact raw terminal state and `pair_progress` covers infinite runs; independent of the fixed interpreter. |
| [OneBarrelFixed.lean](../universality/OneBarrelFixed.lean) | `universal` specializes the fixed interpreter and `finite_universal` transfers finite boards. |
| [OneBarrelCapacity.lean](../universality/OneBarrelCapacity.lean) | `capacity` fits each finite prefix in a strip chosen before the schedule. `terminal` distinguishes halt, left overflow and right overflow. |
| [Deps.lean](../universality/Deps.lean) | Checks the compiled dependencies of the runner and the proofs, including independence of the direct construction from the seven-state graph for both a pair and an arbitrary batch. |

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

* [Counter.lean](Counter.lean) compiles with warnings as errors and
  prints dependencies for five declarations. This is a separate check
  from the 268 declarations in the main audit.
* [Trace.lean](Trace.lean) and [replay.py](replay.py) agree on all 560
  single-helper histories from 12 starts. Dynamic programming counts
  442,981,040 four-call histories with immediate reuse. Five deliberate
  faults give the counterexamples in the log.
* [many.py](many.py) exhausts the expanded room graphs for 1 through 12
  helpers, including partial returns and barrel arrivals. It checks
  336,414 states and 1,116,142 edges. At every size a release one helper
  short permits an incorrect through exit.
* [DirectDemo.lean](DirectDemo.lean) evaluates both writers under three
  schedules and reads back tapes 10 and 11. It also extracts the fixed
  interpreter’s ten-symbol window for Fig. 15.
* [line.py](line.py) tabulates room histories, keeps each site's pending
  return between visits and follows the serialized seven-state wiring.
  Five finite examples match the reference terminal records over
  216,172,628 room calls. The event totals sum the selected path lengths.
  With idle returns deferred, each run also verifies that the event count
  plus the measured outstanding work equals twice the number of calls
  plus five times the number of barrel releases.

### Typeset the paper

[paper.typ](paper.typ) contains the article and the bibliography.
[note.py](note.py) draws the 20 vector illustrations with ReportLab
and compiles the manuscript with Typst. From this directory run

```sh
python3 -m pip install reportlab==4.4.10 typst==0.15.2
python3 note.py
```

Set `UMC_FONTS` to a folder containing the Lora, Lato and DM Mono
files named in [drawing.py](drawing.py). The renderer checks glyph coverage in
the drawings, local link targets and compiler warnings. The figures
read the committed verification and replay logs, replay the two
extremal histories and extract a six-call route from `Flag.lean`.
The renderer also derives the two bank sizes from the interpreter
table and checks both traversals in §6 against the serialized wires.
The [editorial manuscript](Manuscript.md) follows the PDF section by
section and labels the six unnumbered callouts for review.
To refresh the measurements, run `./check.sh > new-results.txt`, compare
the completed log with `results.txt` and use the verified log when
regenerating the PDF.

### Structural lower bound (direct-read normal form)

[Sorter necessity](SORTER-NECESSITY.md) proves that a safe through call starting
at the joint barrel with two direct-terminal read sorters needs a third,
distinct reachable material sorter. The Lean proof exchanges the marble
labels on every material-blind prefix. It also checks the explicit incumbent
routing invariant. This is a conditional lower bound on sorter count, not
global minimality or mechanical qualification.
