# RF-bit: connected candidate physics

[Open the RF-bit in physics](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=rf-bit&layer=physics) · [RF wiring](../library/rf-bit.mjs)

This is one continuous gravity, collision, joint, drive and magnetic-field
world containing two copies of the same eight-wheel Shared Bit (X, Y) and
one merge J. It runs the published RF wiring; no semantic answer moves a
sphere, changes a rocker or injects a replacement on a seam. Prepare
admits the two helpers once. READ admits a C at J.left; FLIP admits one at
X.L. Both are physical boundary releases. Every following movement is
integrated. A post-run comparator checks retained poses, helpers, phases,
ready condition, ordered contacts and exit.

**Important:** the connected candidate reuses the existing M-08/M-18/M-56
models, experimental powered wheel and custom passive Y/return adapters.
The extra J is the existing custom passive-Y guide, not the unmeasured
stock T-16. Long channel spans, fit and support structure are not stock
qualified. The model is not a claim that this construction can be assembled
from unmodified retail parts. The T-16 is a separate documented stock
candidate with opposing inlets; it cannot silently replace a co-directed Y.
Stock measurements, fit, field and repeatability remain open.

## Actual connections

| From | To | Connection |
| --- | --- | --- |
| READ | J.left | external admission |
| J.out | X.S | 2 lifts, track |
| FLIP | X.L | external admission |
| X.Lexit | Done | public outlet |
| X.0 | Y.S | 2 lifts, track |
| X.1 | Y.L | 5 lifts, track |
| Y.Lexit | J.right | curved descending return |
| Y.0 | R0 | public outlet |
| Y.1 | R1 | public outlet |

36 interconnect parts (9 powered wheels), plus the 90 parts of the two
Shared Bits: 126 placed parts, 25 wheels altogether. Each route is generated
from existing reusable geometry and checked against the parent's actual
wires; endpoints are matched to the installed sockets. Both outgoing banks
were moved laterally before lifting; this avoids the interference between
adjacent banks and the return toward X.S. The final contact envelope is
about 2.713 × 5.561 × 1.048 m. Static source-coordinate link screen found
no hits; installed screen at all four starts found no nonadjacent hits,
four adjacent floor/wall contacts above the earlier numerical threshold
and three coincident seams in each frame. These are retained; swept
clearances, supports, actual part interiors and hardware are unqualified.

## Observed results: nominal candidate

Six worlds, one preparation per world, nine requests; all eight admitted
initial-state/operation pairs covered. XY below names the actual poses in
X, Y order (the observer's numeric word uses X as its low bit).

| Initial XY | Operation | Final XY | Exit | Contacts |
| --- | --- | --- | --- | ---: |
| 00 | READ | 00 | R0 | 78 |
| 00 | FLIP | 10 | Done | 24 |
| 10 | READ | 01 | R1 | 25 |
| 10 | FLIP | 00 | Done | 24 |
| 01 | READ | 01 | R1 | 78 |
| 01 | FLIP | 11 | Done | 24 |
| 11 | READ | 00 | R0 | 25 |
| 11 | FLIP | 01 | Done | 24 |

The first READ from 10 and second READ from 01 were consecutive in the
same world, returning R1 twice. From 00 and 11, READ followed by FLIP
also used retained state and helpers. All nine completed calls passed
the actual comparator. No reset between those calls. These nominal
observations do not establish robustness or independence under varying
shaft phase, entry velocity, tolerances or other sequences.

One rejected high-deck design was tested first. FLIP worked, but READ from
00 escaped at the final collar; READ from 10 produced the right logical
result and pose but recorded an additional X/H.data contact. Both were
rejected. The lower return and separated outgoing banks passed the nominal
campaign. Raw failed runs are kept separately.

Browser test: actual candidate view at 390 and 1440 px contained exactly
126 placed parts; mobile executed READ 10→01, R1, with ready status.
No decorative substitute for the actual candidate geometry.

## Reproduce

```sh
node rf-physics/verify.mjs
node rf-physics/test-contract.mjs
node rf-physics/geometry.mjs
node rf-physics/trial.mjs '{"word":1,"requests":["READ","READ"]}'
```

The first verifies receipts against the installed circuit. The second
runs all three semantic representations from all four starting poses
with repeated requests. The third screens installed surfaces; it is
not a full swept-volume certificate. The fourth actually integrates a
world; word 1 is XY=10. Preserve failures and record the exact profile.
