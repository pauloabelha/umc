# Fixed passive splices cannot close the measured common latch

The old tests did **not** run an autonomous same-marble R→B→R. The
468-call grid reinserted between calls. The existing continuous branch
only connected B to a powered ferry; two mirrored docks cover the two
possible B exit lanes, still leaving both crests well below R. We tested
the two missing fixed-guide seams against a deliberately favorable
conservation-of-energy bound at the unchanged measured outputs:

| Last observed checkpoint | Left start: greatest possible COM height | Right start: greatest possible COM height | Lowest admitted next port |
|---|---:|---:|---:|
| Read branch exit, before a prospective fixed guide to B | +32.398 mm | +32.344 mm | +60 mm |
| Blind exit, before any further power | −51.952 mm | −51.956 mm | +60 mm |
| Crest of the presently fitted single ferry, before a prospective fixed guide to R | −30.808 mm | −27.482 mm | +60 mm |

The actual ball center tangent to the unmodified entry deck at the
staged longitudinal coordinate is **+70.654 mm** for R and B. To favor the
candidate we credited just the +60 mm port datum. From the measured pose,
translation and angular velocity, the energy head is bounded by

```text
h_max = y + (|v|² + r² |ω|²) / (2g).
```

This gives a conservative upper envelope because any mass within
radius r has moment of inertia about any center axis at most m r²
(the modeled solid sphere has only 0.4 m r²). It gives all this energy
back to vertical motion at zero loss and leaves no required forward
speed at the destination. Yet the first one-marble seam is short by
at least 27.602 mm, and the blind single-ferry deck by at least
87.482 mm, even on those favorable conditions. For the weaker
starting detents the lower-datum deficits are 27.656 and 90.808 mm,
respectively (1.356 and 4.454 mJ of additional marble energy at 5 g;
no motor electrical estimate). Ordinary inert chutes, longer slopes
or lossless borrowing of the spin cannot fix either gap. This bound
applies from the observed crossings, without a moving-body recontact,
stored energy in the transport, or further positive work. The fixtures
are simulations with nominal releases, not a hardware measurement or
a bound for alternate component layouts, phases, inlets or earlier exits.

Verification: both read branches replay their archived first-call
pose, velocity, time, hinge state and branch; a newer cell-face metadata
field is verified independently. Both installed blind lanes still
touch their intended rotor and reach the old crest. The two matched
disconnected controls still reach the same B mouth but never a rotor
or crest. Six one-release worlds, no reinsertion, no changed drive;
only spin is newly observed. Fresh raw JSON byte-matches. This is a
validated no-go for the short fixed splice, **not** a demonstrated chain.

**Next smallest useful gate:** build just the powered R→B transport on
one known output first, with a cut of the actual support or drive and
same-body B latch change. An extra nominal +60 mm powered stage has a
plausible budget for that seam, but its docking and final transport are
unqualified. B→R after the current single ferry needs a separate
positive-work step: one further nominal 60 mm tier is still short
if the energy gain is capped at that value; real power/kinetic head
must be computed from its measured outlet. A compact higher-rise
alternative or vertically re-laid latch is a different architecture,
not a result. Once both handoffs qualify, freeze repeated caller tests
RBR (last branch equals first) and RBBR (last branch differs)
from both starting detents, using the same retained hinge and original
marble, plus a split-latch control. One-shot powered transfer is neither
that reusable program nor a universality witness.

Run from this directory with Node and Rapier already installed:
```sh
sha256sum -c frozen.sha256
./reproduce.sh | cmp - receipt.json
```
