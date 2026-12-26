# Exact cost of the direct closed DECJZ network

The prior closed-loop theorem bounded all visits by a linear range in
initial value V and width w. A stronger invariant removes that range.
Let p(x) be the population count of the retained binary word x.

On nonzero input, the scan changes each low zero to one and the first
one to zero. If k actual S contacts are made, the new population count
is p(y), where

    k + p(x) = p(y) + 2.

This is a local conservation law, not a count of source instructions.
The actual S-contact trace establishes it; the zero-input scan and T
restoration take exactly 2w actual contacts and leave the word zero.
The unchanged feedback wiring then telescopes over V decrements.
The kernel-checked exact equality (without truncated Nat subtraction) is

    total visits + p(x) = 2V + 2w.

In ordinary arithmetic the cost is 2V - p(x) + 2w. In addition to
existence, determinism and the lack of an outgoing terminal transition
prove that *every* terminal trace from this start has the same length,
exit and final retained store. See scan_count, decjz_count,
countdown_count, and every_countdown_terminal in DecjzCount.lean.

This sharpens the ideal one-room-per-bit separate DECJZ construction.
It does not establish physical crossing timing, stock VTech realizability,
combined shared INC/DECJZ, or a new universality result.

Lean 4.24: build existing universality project, compile Decjz.lean
then DecjzFeedback.lean and DecjzCount.lean with -DwarningAsError=true,
using the same LEAN_PATH. Axiom printout in count.log uses standard
Lean axioms only. Independent explicit fixed-wire Python replay of all
inputs for widths 1–10 is in decjz_count_replay.py and count-replay.log.
