# One Arm Is Enough

[Illustrated note](One-Arm.pdf) · [Local proof](../universality/OneArm.lean) ·
[Network proof](../universality/OneArmNetwork.lean) · [Clean rebuild](../universality/verification.log)

**A sufficient condition for a Marble Rush construction.** The green
lever chooses a side. On one side alone the marble must retain enough
information to distinguish its approach. Three levers then suffice for
each shared switch in either UMC construction. The two approaches may
converge completely on the other side.

Lean proves the computational claim for the rules below. The CPU tests
use estimated dimensions. We have yet to identify a certified stock
assembly or demonstrate transport between sites.

## Why three levers work

Feed A is the ordinary approach. B is a faster approach. Both flip the
lever. A bit of 0 means the upright leans right, so the next marble will
exit left. A bit of 1 means the reverse. The rule is

| Initial bit | A | B | Final bit |
| --- | --- | --- | --- |
| 0 | Common | Common | 1 |
| 1 | Short | Long | 0 |

Call the levers X, Y, Z. XA means feed A at X. Connect the switch entrance
S to XA and the through entrance T to YA. Connect each outgoing track to
one destination as in the [export from Lean](wires.txt).

| Lever | Common | Short | Long |
| --- | --- | --- | --- |
| X | ZA | Exit 1 | ZA |
| Y | ZB | XB | Exit 0 |
| Z | YA | Through | YB |

X holds the bit. Y and Z keep track of the unfinished call. Why does T
work from *either* bit? It first visits YA, ZB, YA. This sets Z and
restores Y, then enters XB. At X the Common and Long tracks both lead
to ZA, so the bit changes without affecting the route. Z now sends the
marble to Through and resets itself. For S, the only long case is S
from zero. The visit to ZB then comes **after** ZA. Z sends the marble
to YB, completing the missing branch and clearing the last helper.

| Call | XYZ before | Contacts | Exit | XYZ after |
| --- | --- | --- | --- | --- |
| S | 000 | XA ZA YA ZB YB | 0 | 100 |
| S | 100 | XA | 1 | 000 |
| T | 000 | YA ZB YA XB ZA | Through | 100 |
| T | 100 | YA ZB YA XB ZA | Through | 000 |

The four checks prove the invariant at every return. A single drop
can forget the approach entirely. **The order of the drops at Z** still
selects which exit the assembled device will take.

## The formal result

`OneArm.Height.exact_walk` reduces each case to the individual contacts
above, including the entire final store. `OneArm.run` evolves every
lever at its actual address in the graph. It accepts no prescribed
call length, cleanup, instruction table or scheduler. One step counts
one impact and the subsequent fixed connection.

* `simulate` gives between n and 5n impacts for n old steps when
  instantiated with `Height.correct`. `reflect` recovers the old run
  and the complete encoded store from *any* terminal arrival.
* `Height.universal` transfers the fixed Minsky interpreter. The graph
  starts at cell 0, port 13. Each of the 1,666 old sites per cell becomes
  three levers. Only a finite inscription varies. The equivalences cover
  raw halting, the decoded final configuration relative to the head and
  arbitrarily long prefixes precisely on nonhalting inputs.
* `finite_universal` and `extend` handle finite intervals and keep
  overflow separate. `direct` transfers the direct compilation, including
  absolute head position. The [clean verifier](../universality/verify.py)
  requires the main reports and permits only `propext` and `Quot.sound`.

### If the second feed resets the lever

A second construction uses a different behavior at B. Drop the marble
onto the right paddle. It must always leave by its own right track,
setting the bit to 0. This is the toggle switch with a set line of
[Ani et al., WALCOM 2022, §2.2 and Figure 10](https://erikdemaine.org/papers/GadgetsIO_WALCOM2022/paper.pdf).
The extra right track is essential to this construction. If a forced
right and an ordinary right always have identical continuations, the
[forced-side obstruction](../lean/Forced.lean) applies.

Here is the direct four-lever substitution in `OneArm.Reset.circuit`.
For this table Q is the ordinary feed and R the reset. Write the gate
name first. Start S at AQ and T at CQ.

| Lever | Ordinary left | Ordinary right | Reset right |
| --- | --- | --- | --- |
| A | BQ | DR | DQ |
| B | CQ | CR | Through |
| C | AR | BR | Exit 0 |
| D | AQ | BQ | Exit 1 |

At boundaries ABCD is (b, 0, 0, b). The four walks have lengths 8, 2,
7 and 6 in the same row order as the three-lever table. Each restores
the encoding with b complemented. `OneArm.Reset.universal` gives the
same global theorem. The [reset trials](../reset-feed/README.md) test
one lever, including an approach on a separate horizontal track.

## A test that can fail

The [single-station test](../single-jump/README.md) isolates the effect
of drop height. Its separate-feed variant uses a ramp for A and a
vertical drop for B. We repeated that variant at three sites in one
physics world. One marble and all three hinges persist through each
word. The [bench](bench.mjs) uses the [wires](wires.txt) exported by
[Netlist.lean](Netlist.lean). Only the measured receiver and its station
select the next destination. The [scorer](audit.py) is separate.

**The transfers are staged.** Every two seconds the fixture repositions
the body at the next inlet with zero velocity and spin. The sites have
no physical interconnects. This is a test of repeated receiver choices
and retained mechanical state. It cannot establish autonomous operation.

| [Protocol](PROTOCOL.md) | [Result](summary.json) |
| --- | --- |
| All 16 four-call words × two initial bits × two rates | 64/64 words, 256/256 calls, 1,024 contacts |
| Remove Long at Z and call S from zero | Both rates gave the wrong through exit after four contacts, with XYZ = 110 as predicted |

A useful next test is the link from Z Long to YB. The marble must arrive
with sufficient energy to reach Long again when Y is set. It must also
reach Common when Y is clear. Test both starting tilts with no re-release
or intervention at the handoff. A full realization needs compatible
handoffs along every wire, including the return lifts, with repeatable
bounds on positions, speeds and spin. A finite demonstration alone does
not establish those bounds for arbitrarily long computations.

## Reproduce

Install the repository dependencies with `npm ci`. Use Node 24.24.0,
Lean 4.24.0 and Python 3.9 or later. From this directory run

```sh
set -eo pipefail
(cd ../universality && lake build && python3 verify.py --jobs 3 --examples)
sha256sum -c sources.sha256
bash replay.sh | python3 audit.py | cmp summary.json -
(cd ../single-jump && sha256sum -c sources.sha256 && bash replay.sh | python3 audit.py | cmp summary.json -)
(cd ../reset-feed && bash replay.sh)
```

To render the note, run `python3 note.py` with ReportLab 4.4 and the
Google Fonts static TTFs for Lato, Lora and DM Mono. Set `UMC_FONTS`
to their common parent directory. The PDF is independent of the verifier.
