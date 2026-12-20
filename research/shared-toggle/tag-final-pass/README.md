# Final terminal pass: abstract tag machine, kernel audited

This formalizes a bounded missing fact suggested by the proof of Lemma 1
in Maurice Margenstern, [*About Universal Cellular Automata*, §2.2.1,
pp. 97–99](https://arxiv.org/pdf/1304.6316#page=4). It explains what
self-production actually protects; it does **not** formalize Minsky tape
encoding, microstate synchronization, or strong output decoding.

**Exact entry precondition.** One has already reached the abstract tag
queue `ω ++ [Z,Z,PAD]`, where the terminal data word `ω` contains neither
the fresh marker Z nor the separately recognizable fresh padding letter.
Delete two per action. A terminal letter consumes its pair and appends two
copies of itself. Leading Z deletes its pair without appending and halts.
A list shorter than two is invalid. We choose a reserved PAD to make
decoding independent of prior knowledge of the expected output length;
this is a concrete choice, not a claim that every padding choice works.

**Exact conclusion.** The kernel-checked `terminalPass` relation reaches
its first halt after `ceil(|ω|/2)+1` tag steps. With even `|ω|`, the
marker consumes Z,Z and leaves a single PAD followed by duplicated data
pairs. With odd `|ω|`, the final data singleton consumes the first Z,
and the remaining Z erases itself together with PAD. The data pairs are
in the original order of the first member of each pair (and of the final
singleton), with no post-halt rotation. `terminalPassAccum` also states
the exact ordering of a general queued suffix to the right of the marker.
The decoder drops precisely the optional leading reserved pad and
requires identical adjacent two-token pairs; it rejects stray marks,
stray pads, mismatched pairs and odd tails. The output equals the
preexisting logical word on the paired domain by `paired_round_trip`.
Arbitrary unpaired material is not preserved: the concrete [7,9] tag
word yields only [7] after decode. Adjacent deduplication is also wrong:
[7,7,7,7] encodes [7,7], not [7].

**Still-open exact link.** A future formal bridge must prove that a
recognized Minsky cycle boundary represents the intended protected tag
queue, that each state-1–7 copying/restoration cycle advances the same
logical queue, and that its AAA mechanism leads to an actual q3/0 halt
whose right tape region projects to the abstract pair sequence with
classifiable header/pad and no unresolved logical rotations. This Lean
file neither assumes that the Python fixture's observed yA/yAA shapes
are exhaustive nor uses them as evidence for that general bridge.
The preceding Cocke–Minsky source-machine-to-tag compiler also remains
outside this lemma.

Lean 4.24.0: `lean FinalPass.lean`. `audit.txt` records a successful
kernel run in 0.648 s wall. Axioms are at most standard Lean
`propext` and `Quot.sound`; no compiler trust, choices or sorry.
