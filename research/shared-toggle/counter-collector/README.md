# The low completion path reaches the collector datum

The unchanged open two-bit register and a new passive receiver join at
the low gate's left port. One ball rolls down the existing Ramp shape
(three cells long, one down) and across a level two-cell dock. No body
is added or repositioned after initialization; the observer only reads
the same simulation body. The final dock center-line datum is five
cells west of the low exit and one below it. The adapter uses the
existing gate aperture's continuous offset, not a new cell-size rule.

- 4/4 low completions at the shared base elevation from initial 0/2
  at 960/1920 Hz. Output center heights are 10.88–10.97 mm and
  lateral offsets +12.02–12.24 mm, at outward speeds 1.16–1.18 m/s.
  The independently bracketed dock-plane chord crosses inside the
  frozen aperture. State held for a further quarter-second.
- 4/4 high exits and held states remained correct with the receiver
  present. Unextended high exits are around 0.55–0.62 m/s outward,
  substantially slower than the downhill low path.
- 4/4 matched ramp cuts left the downstream solid dock in the same
  place but produced no chord crossing of its aperture in six seconds.

This is a physical simulation of one passive collector lane, not a
common 3-to-1 merge, lift capture, tolerance qualification, lattice
swept-volume certification, manufactured kit, or autonomous loop.
The receiving mechanism must accommodate dissimilar speeds, height
and horizontal alignment. In particular, the two unextended high
exits move in opposite directions; route them to a common work plane
before qualifying a merge.

```sh
cd research/shared-toggle/counter-collector
set -o pipefail
sha256sum -c frozen.sha256
node replay.mjs ../../.. | cmp - receipt.json
```
