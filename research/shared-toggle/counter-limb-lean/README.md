# From two switch leaves to an arbitrary-width counter bank

An INC marble enters the **B line** of its current limb. The line
toggles B and feeds the **A switch**. A still carries the old bit, so
the switch sees the correct branch before toggling A. The two leaves
now agree. Old zero takes the ordinary exit; old one enters the next
limb. DEC exchanges A and B and propagates on old zero instead.

```text
       toggle one copy        branch on the other copy
 INC  B.line ----------------> A.switch ---- old 0 ----> ordinary
                                   |
                                 old 1
                                   v
                                next limb

 DEC  A.line ----------------> B.switch ---- old 1 ----> ordinary
                                   |
                                 old 0
                                   v
                                next limb
```

Compare [the literal source](../counter/compiled-counter.mjs), function
`bank`. The Lean machine stores both leaf bits separately, uses one
step per primitive transit, and directly encodes these immutable local
wires. A direction denotes the mirrored entry path, not a controller
consulted by the mechanism. Routing never reads an arithmetic value.
The only abstract boundary is the top carry/borrow port; the bank's
original top-borrow wire leads from that boundary back to its INC inlet.
In the source, the six-leaf caller tag distinguishes post-rollback zero
from raw INC overflow. The tag is verified separately in [ThreeBlind](../lean/three-blind/README.md);
the whole tagged wrapper has not yet been flattened or refined in this
Lean project.

| Declaration | What it establishes |
| --- | --- |
| `literalRipple` | At any width, induction on the actual remaining limbs gives the exact next boundary, complete retained limb word, and transit count. An already consumed lower prefix stays untouched. |
| `inBoundsInc`, `positiveDec` | Ordinary INC and positive DEC give the arithmetic successor and predecessor at the bank exit. |
| `incEdge_iff`, `decEdge_iff` | INC takes the top edge exactly at capacity; DEC's open borrow takes it exactly at zero. These are distinct calls, not distinct physical exits on the untagged whole bank. |
| `zeroRollback` | From the all-zero word, two literal transits per limb give the all-one borrow edge; with that exact retained word, the paired INC pass restores all zeros two transits per limb. No bit is initialized anew at the seam. |
| `noEarlyExit` | A trace measured to a later boundary cannot have reached a terminating bank boundary earlier. |
| `ordinaryExtension` | Appending higher limbs changes neither the low word, first ordinary exit, nor transit count when the original lower word did not hit the edge. This does not by itself prove preservation for the entire programmable machine. |

The zero-width base case denotes reaching the end of the recursive wiring,
not an admitted board with a physical entrance and no limbs.

## Relation to Minsky

Dudenhefner's [CM2, Definition 2](https://doi.org/10.4230/LIPIcs.FSCD.2022.16)
uses two registers. INC increments and falls through. DEC falls through
without a change on zero, and decrements and jumps to its explicit
destination otherwise. Our tagged endpoints are named for both DEC
cases, so the proposed dispatcher can wire its zero exit to fallthrough
and its positive exit to that target. INC's capacity exit must remain a
distinct finite-machine outcome, never a source halt. The arithmetic
proof here does not implement the caller dispatch or demonstrate that a
mechanically realized return reaches the next instruction port.

Dudenhefner's Theorem 6 and its cited Coq result establish undecidability
of **halting** for the reference instruction set. That is not a
substitute for an output-preserving interpreter proof. The next
obligations are to ground the tagged wrapper and two-bank program
dispatch in actual leaf wiring, and then prove the encoding, finite
prefix extension, halt, and decoder for a chosen universal reference.
The separate 7×4 route must also reconcile its [observed singleton
divergence](../tag-terminal-encoding/README.md) with whichever source
termination convention is used; the counter bank does not fix that tape
boundary.

## Reproduce

From this directory with Lean 4.24.0 on PATH:

```sh
set -o pipefail
node export_trace_check.mjs | cmp - TraceCheck.lean
lake build
```

`TraceCheck.lean` checks every individual selected leaf, line/switch
inlet, and old bit in 28 archived-generator inputs (all words at widths
1–3, both commands), isolating the open borrow segment on zero. These
cross-checks link the hand-transcribed local wire types to the JS
implementation; they do not replace the arbitrary-width induction.
No geometry, collision, made hardware, or universality is proved.
