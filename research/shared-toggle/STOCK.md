# Can stock Marble Rush parts realize the shared switch?

**Open as of 21 December 2026.** The [two universality proofs](universality/README.md)
use one marble, fixed routes and a bit that two different entrances can
change. The wheel has a clear commercial counterpart. The missing evidence
is a reusable shared bit with the right exits.

### One entrance and two outlets

[Two Meetings](one-barrel/Two-Meetings.pdf) · [One-barrel proof and tests](one-barrel/README.md)

One barrel can perform both releases. On the first, private levers
return the control to the barrel and send one local helper through
the data lever. On the second they return the helper home and release
the control. The [Lean construction](universality/OneBarrelBatch.lean)
works at any positive helper count satisfying the exact tipping law.
It uses three material sorters per site. The first stock experiments
are mixed-load discharge and reset at M-18, followed by recovery of
both marble types on distinct routes at M-56.

Can a clever arrangement dispense with the sorters? For a finite room
with bounded resident inventory, [`SingleSpout.no_shared`](universality/Balance.lean)
rules out any network in which each piece's successive destinations
are fixed in advance. That includes single-spout barrels with arbitrary
waiting behavior. This obstruction concerns the shared switch. It leaves
other computational designs open.

### The earlier two-barrel construction

[After Left Comes Right](relay/After-Left-Comes-Right.pdf) · [Wiring, manuals and tests](relay/README.md)

The lever in the pit has one entrance. The next marble always flips it
and follows its new tilt. A through request can send a local helper to
that entrance while the travelling control marble waits. This design
uses extra marbles, two fill-and-tip barrels and four material sorters per
site. The [Lean proof](universality/BatchRelay.lean) includes any positive
number of helpers with the specified release behavior. It uses ordinary
centered drops throughout. Stock release, sorting, reset and connected
transport still need to be demonstrated.

### Earlier designs with distinguishable approaches

[One Arm Is Enough](one-arm/One-Arm.pdf) · [Wiring and replay](one-arm/README.md)

A pit can erase the lateral offset yet leave a speed difference.
**One outgoing arm can forget the approach completely.** If two
approaches flip the same lever and the other arm distinguishes them,
three such levers implement the shared switch. A second design needs
four levers if one approach unconditionally resets the bit and keeps
a private exit. Both [complete proofs](universality/OneArmNetwork.lean)
include halting, output and divergence for extensible ideal machines.

VTech's [Raceway challenge](https://www.vtechtoys.com/assets/data/products/%7B680C4781-3E26-4671-B452-4097394CBE96%7D/manuals/Marble_Rush_Raceway_Set_Challenge_Manual.pdf)
varies tower height and records travel distance on page 3. It gives no
post-toggle speed guarantee. We tested a [bare lip with three straight
receivers](single-jump/README.md) in the simulator. A separate
[reset trial](reset-feed/README.md) used a lateral offset on the right
paddle. Both require reliable interconnects and tests on commercial parts.

## What the manuals establish

We checked the 24 distinct VTech PDFs in the [archive](../../references/README.md)
(224 pages including build sheets and product releases). Their page counts
and SHA-256 digests match the manifest. The [seven previously unavailable
documents](../../references/README.md#december-2026-link-check) were also
reachable online. Only some manuals describe the internal action of a part.
Regional variants and undocumented uses remain possible.

| Part or mechanism | Evidence | What remains to check |
| --- | --- | --- |
| M-09 Ferris wheel | [Ultimate XL100E build guide](../../references/vtech/ultimate-xl100e-build.pdf), inventory on PDF p. 2 and steps 2-2 and 3-21. The [French manual](../../references/vtech/ultimate-xl100e-manual-fr.pdf) shows the wheel on p. 6. The [US manual](https://www.vtechtoys.com/assets/data/products/%7BAE1C7AB7-F2A8-4A1A-AA40-CF7E95CCDA62%7D/manuals/542300_IM.pdf#page=6) describes continuous rotation while switched on. | UMC's [eight-pocket lift](../../src/components/ferry.js) follows the same design. Its 8 s period, 60 mm rise, 180 mm reach, pickup and discharge geometry are modeling choices. Measure the real handoff and test the range of arrival phases. |
| Green T-shaped lever in a pit | The [user's observation](../../USEFUL-ITEMS.md#t-gate-observation-record) gives the exit and final position for each initial position. | One inlet and two outlets. Identify the part and test both materials on repeated visits. |
| M-04, orange junction | [5036 construction guide](../../references/vtech/5036_FR_Adventure-Set-S100_Guide-de-Construction.pdf), steps 2-8 to 2-10. [VTech's Spiral Starter challenge](https://www.vtechtoys.com/marblerush/spiral-starter-set-challenges) describes the orange splitter as random. | The description concerns a different mechanism. It gives no evidence about the green lever. |
| M-18, green barrel | [Tip & Swirl, 5296](https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4), step 1-3, and [VTech’s fill-and-tip challenge](https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges). | Measure the load table for mixed marbles, complete discharge and reset. |
| M-56, magnetic zipline | The [Dino FAQ](https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set) specifies metallic marbles. [Build 6](relay/README.md#stock-experiments-in-order) locates a track under the cable. | Test whether ordinary marbles reach an independent, reusable route. |
| Path selection dial | [Magnetic Magic](https://www.vtech.co.uk/assets/data/products/%7BFEA2B4DE-06FB-E01C-E053-0A710467E01C%7D/manuals/559803-Marble-Rush-Magnetic-Magic-instruction-manual-0308-FINAL.pdf#page=8), p. 8, specifies a hand-set dial with left, right and random settings. | A selector does not establish that each marble changes the setting. |
| Coupled motion | [Magnetic Dino Adventure](https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=11), p. 11, describes a magnetic trigger in the mouth that also moves the tail. | A promising place to look for coupling. The manual gives no two-state transition table or guarantee of automatic reuse with one marble. |

## Which part is the T-gate?

The identifying observation concerns the **green lever inside a pit**.
A marble flips the lever and leaves on the side it has just moved to.
The [5194 manual](../../references/vtech/super-action-5194-manual-de.pdf)
shows the orange M-04 and green M-18 separately on printed page 7.
In set 5296, M-18 collects and tips a load. We have no confirmed part number for the alternating T lever.

### What the ordinary drop proves

Start with the lever leaning left. The marble makes it lean right and
exits right. The next marble makes it lean left and exits left. Label the
resting mechanism by the **next exit**. With left outlet 0 and right
outlet 1, the first passage reads 1 and stores 0. The second reads 0
and stores 1. [Lever.lean](lean/Lever.lean) proves the translation to
the ordinary graph step and the resulting binary increment with overflow
for any finite bank of such levers.

The [simulation test](../../tests/lever-orientation.test.js) measures
the upright from its rotation before and at each exit, then checks it
again 250 ms later. All 16 drops matched the rule across both starting
positions and both step rates (960 and 1920 Hz). Each run uses the same
marble for four drops without resetting the hinge. These measurements apply
to the [simulated gate](../../src/components/t-gate.js). The dimensions,
retention and usable paths of the stock part still need verification.

The key question for the [two-lane design](transverse/README.md) is
whether the pit preserves where the marble came from. For each starting
tilt, compare two entry paths at the same outgoing arm. If the pit
centers both trajectories identically, a downstream divider cannot
separate them by position.

## A test with two passages

Call the ordinary drop **S**. The proposed second approach **T** is
the through line (called **L** in the paper). The letter T here is
unrelated to the lever's shape. S takes the exit named by the *old* bit.
T always takes its own exit. Each passage flips the same bit.
The [formal primitive](lean/UMCFormal.lean) uses the
names `switch` and `line`. [`step_primitive`](lean/Ports.lean) proves this
is precisely one step of the numbered graph used by both compilers.

Initialize bit 0 with the lever leaning right and bit 1 with it leaning
left. Feed the same marble again only after it exits and the mechanism
settles. Leave the latch alone between passages.

| Initial bit | Entrances | Exits in order | Final bit |
| --- | --- | --- | --- |
| 0 | S T | 0, through | 0 |
| 0 | T S | through, 1 | 0 |
| 1 | S T | 1, through | 1 |
| 1 | T S | through, 0 | 1 |

The final bit agrees in both orders. **The branch taken by the marble
changes.** As a cross-check, compare S S with S T S. The two S exits
should differ in the first experiment and agree in the second. Verify
retention with another read, vary the delay and launch conditions, and
record every stall, escape and unintended exit. Passing these tests would
justify trying a connected return. A compositional proof also needs a
repeatable range of inlet and outlet conditions, as in [Passage.lean](universality/Passage.lean).

## Why more independent alternators cannot solve this particular problem

Suppose each element has a private list of destinations. Its first visit
uses the first destination, its second visit the second, and so on. Lists
can be arbitrary. Wires, merges that forget the incoming path, independent
alternators and a lift with a single phase-independent destination all fit.
The wiring may contain feedback. An element cannot tell which path led
to it or change another element's list.

**Exchange lemma.** If both orders of two serial inputs terminate from
the same initial configuration, they visit each element equally often
and produce the same counts at every exit.

*Proof.* Keep a tally of pending visits, initially one at each requested
entrance. A move spends one pending visit, advances that element's list
and adds a visit at its destination. Two moves at different elements can
be made in either order with identical results. Two moves at the same
element give the same next configuration. Thus any chosen legal move
can be brought to the front of a terminating computation by induction on
its length. Applying this argument successively to a second terminating
computation gives the same final tally and list positions. Each serial
order is one such computation, with the other input left waiting until
the first has exited. The tally belongs only to the proof. The experiment
uses one marble. ∎

Starting at zero, S T sends one marble passage to exit 0. T S sends
none there. The exchange lemma therefore rules out **every implementation
of this interface** using just these independent elements, even with
extra private memory. See [Abelian.lean](lean/Abelian.lean),
`SingleInlet.serial_exchange` and `SingleInlet.no_implementation`. This
uses the abelian network principle of [Bond and Levine](https://arxiv.org/abs/1309.3445).

This result leaves other routes to universality open. A part that senses
arrival direction or timing, or two paths mechanically linked to one
latch, can fall outside the model. A measured order effect alone would
only falsify the model for that apparatus. It would still have to pass
the full switch contract.

### How often can an independent lever be visited?

Choose a possible path of length k from a gate to an exit. Every pair of
visits takes the first edge once. Working backwards from the single
arrival at an exit gives fewer than 2^(k+1) visits in any terminating
run. [Visits.lean](lean/Visits.lean) proves this even for an infinite graph
and gives a uniform bound for a finite quotient by gate types.
[SwitchingFlow.lean](lean/SwitchingFlow.lean) proves that a balanced
finite list of local departures certifies actual termination and that
every terminating path has such a certificate. These arguments extend
Lemmas 1 and 2 of [Dohrau et al., ARRIVAL](https://arxiv.org/abs/1605.03546).
They constrain the independent model. Neither is an impossibility
theorem for Marble Rush.

## Would forcing one side suffice?

Suppose an extra entrance can force either exit. Every departure on
side i leaves the next ordinary read set to the opposite side. If each
side has only one continuation, even an arbitrary network of these
stronger gates cannot realize the shared switch.
[`Forced.no_implementation`](lean/Forced.lean) proves this separately,
since the exchange lemma assumes only one kind of visit.

Here is the key step. Keep calling S. If an ordinary entrance recurs,
both of its outgoing paths must recur. Otherwise, after the last use
of the missing side, every visit would set the next ordinary read to
that side. A later ordinary visit would have to take it. Consequently
a successful T path cannot touch a rocker readable on a recurrent S
path. Its remaining route to the through exit would also be available
to repeated S calls. This leaves S unable to tell that T was called.
The formal proof expresses recurrence using closed sets of positions
and stores, so it also works with infinitely many rockers.

## A way around both obstructions

Let both approaches toggle one rocker normally. Separate the marble
positions **across each outgoing arm** before they converge. Send the
far lane on either arm to its own outlet and join the near lanes.
The rocker supplies the side. The marble supplies the approach.
[Lean proves the resulting routing theorem](universality/Bands.lean)
even for varying landings inside ordered bands. The
[staged experiment](transverse/README.md) tests the two approaches,
the height split, the common outlet and a control that erases the
distinction. A commercial realization would need actual feed and catch
geometry that preserves it on both sides.

## What has already moved in simulation

Our [custom two-port fixture](two-port-tolerance-next/README.md) passed
468 staged collision calls across nine inlet conditions. In the 54 blind
passages with coupling the read bit changed every time. In 54 matching
trials with the coupling split it never changed. An external fixture
supplied the entries. Neither stock construction nor autonomous cycling
follows from this experiment.

Run the Lean checks and the matching JavaScript experiments from the
repository root with Lean 4.24.0 and the Node dependencies installed.

```sh
(cd research/shared-toggle/lean && lake build && bash check_route.sh)
node --test tests/universality.test.js tests/lever-orientation.test.js
```
