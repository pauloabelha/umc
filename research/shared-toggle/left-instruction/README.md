# Left move with orientation-specific entry and exit

Minsky §14.6 pp.271–273 specifies a write → move → read convention
and works out the right macro; it does not give a separate left table
in those pages. Here the *same* tag rules implement write-zero/left
under an explicit changed representation: A is the right stack, B
is the left stack. In each stack the nearest cell is the least
significant bit. Moving left pushes the newly written zero onto the
right stack, pops the left stack and routes by the popped bit.

The frozen, independently implemented binary-tape oracle matched all
256 inputs (L,R=0..15), including both parities and the blank case.
With no orientation change, the minimal negative (L,R)=(1,0)
reports (L',R',read)=(2,0,0) instead of (0,0,1).
The Lean theorems establish the exact same orientation-specific
contracts and step counts for arbitrary counters, by applying the
already-proved source rewrite to the representation explicitly.

This does NOT permit just aliasing the exit names of a rightward
instruction to the next leftward one. Such aliasing leaves the two
blocks in the original order. We still need an actual reorder or
a different fixed-order macro, before claiming mixed-direction
programs. No 7×4 or mechanical result is asserted here.

```sh
set -o pipefail
root=/path/to/umc
sha256sum -c frozen.sha256
python3 verify.py "$root" | cmp - receipt.json
bash lean-replay.sh "$root" | cmp - receipt.lean.txt  # Lean 4.24.0
```
