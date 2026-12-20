# Can stock Marble Rush parts realize the shared switch?

**Open as of 20 December 2026.** The [two universality proofs](universality/README.md)
use one marble, fixed routes and a bit that two different entrances can
change. The wheel has a clear commercial counterpart. The missing evidence
is a reusable shared bit with the right exits.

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
| M-04, possible match for the observed alternating gate | The Ultimate guide shows two orange pieces in the inventory and their placement at steps 2-9, 3-17 and 3-21. The [original report](../../USEFUL-ITEMS.md) describes alternation. | The shape suggests a candidate. Identification, retention and a second actuating path are unconfirmed. The [simulated T-gate](../../src/components/t-gate.js) has one inlet. |
| M-18, seesaw candidate | [Super Action 5194](../../references/vtech/super-action-5194-build.pdf), step 2-9, and [Vertical Run](../../references/vtech/5801-Ultimate-Vertical-Run-V100.pdf), inventory on p. 2. | Check whether either end can change a retained state while delivering the marble to a usable exit. |
| Path selection dial | [Magnetic Magic](https://www.vtech.co.uk/assets/data/products/%7BFEA2B4DE-06FB-E01C-E053-0A710467E01C%7D/manuals/559803-Marble-Rush-Magnetic-Magic-instruction-manual-0308-FINAL.pdf#page=8), p. 8, specifies a hand-set dial with left, right and random settings. | A selector does not establish that each marble changes the setting. |
| Coupled motion | [Magnetic Dino Adventure](https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=11), p. 11, describes a magnetic trigger in the mouth that also moves the tail. | A promising place to look for coupling. The manual gives no two-state transition table or guarantee of automatic reuse with one marble. |

## Which part is the T-gate?

The strongest match is **M-04**, the orange junction. The [5036
construction guide](../../references/vtech/5036_FR_Adventure-Set-S100_Guide-de-Construction.pdf)
shows it at step 2-8 between the red T-04 and blue T-07 tracks.
Steps 2-9 and 2-10 add the feed from above. Compare the [US Spiral
Starter photograph](https://www.vtechkids.com/assets/images/default/brands/marblerush/SpiralStarter_Challenges_ProdImage.jpg)
with that completed assembly. The [5194 manual](../../references/vtech/super-action-5194-manual-de.pdf)
shows M-04 and the green M-18 separately on printed page 7. The Ultimate
guide reuses M-04 in steps 3-17 and 3-21 alongside different tracks.

[VTech's Spiral Starter challenge](https://www.vtechtoys.com/marblerush/spiral-starter-set-challenges)
describes the orange splitter as random. The earlier observation reported
alternation. These call for an experiment. Balanced exit counts alone
cannot decide between them. Record the order of exits, the position of
the mechanism before and after each passage, and the effect of changing
the approach while holding the starting position fixed.

The pictures identify the assembly points. They do not measure the
available width, certify retention, or show a second independent output
channel on either arm. The 3 × 3-cell [simulated gate](../../src/components/t-gate.js)
is a proposed mechanism. Its dimensions cannot be inferred from the
manufacturer's drawings of M-04.

## A test with two passages

Label the entrances **S** (switch) and **T** (the through line, called
**L** in the paper). S takes the
exit named by the *old* bit. T always takes its own exit. Each passage
flips the same bit. The [formal primitive](lean/UMCFormal.lean) uses the
names `switch` and `line`. [`step_primitive`](lean/Ports.lean) proves this
is precisely one step of the numbered graph used by both compilers.

Start each row from the same complete setup for its initial bit. Feed the
same marble again only after it exits and the mechanism settles. Leave the
latch alone between passages.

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
node --test tests/universality.test.js
```
