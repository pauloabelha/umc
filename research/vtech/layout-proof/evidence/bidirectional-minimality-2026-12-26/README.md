# Two switches suffice for modular INC/DEC; wrap reports change the minimum

**L2, ideal UMC; L1, conditional discrete OneBarrelNet. No L0 assembly
certification or measured physics.** This small experiment is motivated by
the new shared-memory lesson on main 88c81a97f7b8c075efe974e75f62ae7df6c8f24c.
It does not change that book, its reported traces, or its stronger interface.

## A smaller machine with a strictly weaker interface

If we ask only for arithmetic modulo four and a common completed-call exit,
the four-switch paired register is unnecessary. Ordinary binary pose memory
A (low bit) and B (high bit) suffices with two shared switches and fixed wiring.

| Site | Branch new 0 | Branch new 1 | Fixed Blind outlet |
| --- | --- | --- | --- |
| A | B.Blind | EXIT | EXIT (unused) |
| B | A.Branch | A.Branch | EXIT |

INC enters A.Branch. As usual it flips A; carry goes through B.Blind.
DEC enters B.Branch, flips B irrespective of its old value, then enters the
same INC chain. This is the identity `x - 1 = x + 2 + 1 (mod 4)`.
Flipping B adds two modulo four. If INC propagates a carry, B is flipped
again and the two writes cancel. Both inputs use the exact same two stored
bits and wired assembly. No separate opcode flag or reset is introduced.

The machine has only one public exit. In particular, it **cannot say when
INC overflowed or DEC underflowed**. It is not a DECJZ implementation and
cannot diagnose capacity. The stronger paired machine in the booklet has
distinct wrap outputs and is not superseded.

Lean `ModularPair.exact` checks the literal six-wire graph for every physical
binary value and request (no native_decide, custom axioms or sorry);
the exact counts are 1/2 visits for INC and 2/3 for DEC, depending on the
initial low bit. `missing_carry` rejects a suppressed wire. The two-switch
lower bound for *this weaker problem* is the four retained values versus two
states of a single switch.

The separately implemented ideal and native executors replay 3264 runs,
10608 requests, 21216 crossings, 93860 executed contacts and 1612 pending
contacts (102 schedule policies/seeds; repeated mixed requests and all inputs).
Native state and helper debt persist between external launches. Source
Git blobs of the two engines are checked in verify.mjs; no substitution of
answers into the executor. The device-site count for this conditional
substitution is 14 before transport/lifts, not a qualified physical BOM.

## Stronger interface: exhaustive finite search

Require INC and DEC to give the correct four-valued modular result *and*
normal, positive wrap, and negative wrap exits, with a different entrance
for each request. Merging distinct ordinary INC/DEC exits into one can only
weaken the specification, so impossibility with a common ordinary exit
also excludes the original stronger interface. Every outlet gets one fixed
destination in 2N inlet ports or 3 terminal ports. Intermediate feedback,
arbitrary repeated visits, non-standard data encodings, and multiple
boundary states encoding each logical number are all allowed. No additional
state external to the N ideal switch bits is allowed.

A call from a known inlet has at most 2N × 2^N distinct in-flight
configurations. A repeated configuration before first exit is a cycle,
not successful completion. In any nonempty closed representation, repeated
INC visits eventually enter a cycle. Choose a state on that cycle decoding
to zero. Since INC is modulo four, the period must be a positive multiple
of four (up to 2^N); its last step within each block of four must have the
positive wrap exit. Label that cycle by 0,1,2,3 and propagate labels under
both operations. A wrong output, nontermination or inconsistent label
rejects the candidate. If the relation exists, this reachable closure
cannot reject it; if closure passes, the constructed labels supply an
actual closed reusable representation. Relabeling physical sites makes
the INC entrance's site zero without loss of generality; both port types
are checked separately. No encoding or return path is assumed.

| N | All fixed wire tables | Tables containing all 3 exits | viable INC-cycle seeds | candidate DEC entries | witnesses |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 125 | 6 | 0 | 0 | 0 |
| 2 | 117649 | 20460 | 56 | 168 | 0 |
| 3 | 387420489 | 95750430 | 868512 | 4342560 | 0 |

The counts are from exhaustive-wrap.cpp and include labeling/symmetry
multiplicities, not unique isomorphism classes. This finite exhaustive
result has not yet been kernel-proved in Lean. The known four-switch
construction is an upper bound (main's exact bidirectional-two-bit.mjs
with 918 native replays). Thus the **checked finite-search minimum** for
this three-exit interface is four ideal S/L switches, not four physical
rockers or a global lower bound over all possible mechanical devices.

As a check on the distinction, exhaustive-modular.cpp allows a single
normal exit only. It enumerates all 5^6 two-site fixed wire tables and
all two entrances and four-state cyclic encodings, and finds 320 labeled
witnesses, including 20 using ordinary binary coding. The first ordinary
binary witness is exactly the two-site graph above. These are not
minimum-stock-kit claims and not proofs that a one-room switch is physically
qualified.

## Reproduce

From this directory in the VTech tree, with Lean 4.24.0, Node and C++17:
 
```sh
lean ModularPair.lean
c++ -std=c++17 -O3 exhaustive-wrap.cpp -o /tmp/umc-wrap-search
/tmp/umc-wrap-search
c++ -std=c++17 -O3 exhaustive-modular.cpp -o /tmp/umc-modular-search
/tmp/umc-modular-search
node verify.mjs
sha256sum -c SHA256SUMS
```

No measurement was added. M-61 remains a documented candidate for one
merge/powered seam; actual stock rocker, M-18 threshold, repeatability,
port capture and assembly fit remain open.
