# Minsky-style alternate route: one shared, finite counter

For each bit, reuse the paired switch of Ani Fig. 15, with separate INC
and DEC entries. INC advances carry on old 1 and exits on old 0; DEC
advances borrow on old 0 and exits on old 1. A zero DEC changes all
bits to 1 in transit, then uses the same INC path to restore all to 0.
This requires a real rollback wire. Its removal stops all three tested
widths. Without a tag, zero DEC and overflow INC reach the same WRAP
port with exactly the same stored state. No downstream stateless routing
can tell them apart.

To distinguish the outputs, an ideal extra bit has four physical
entrances in the plan: C branches and flips; F, G and H each flip blindly
with their own independent exits. F marks DEC before entry, G clears the
mark on positive DEC. WRAP uses C: old 1 exits zero and clears; old 0 enters
H, clears and exits overflow. Ordinary INC completion leaves the bit clear.
The four-entry latch is an explicit **unbuilt** extra part. It is not
quietly supplied by the two-entry primitive.

`node counter.mjs`: each circuit passed 224 interleaved calls across
widths 1–3 and all initial patterns and rejected three missing-rollback
wires. Arithmetic is an independent output oracle; dispatch is only fixed
wire traversal and bit flips. In the bank, INC and positive DEC take at
most 2n primitive passes; zero DEC takes 4n before the wrapper. The
standalone DEC construction needs only one switch-line per bit but has a
separate reverse blind rollback chain; cannot put INC on the same fixed
outputs without additional wiring.

Not a complete Minsky machine: still missing a reusable dispatch for a
fixed program with multiple call sites, initialization and output, growth
proof for this representation, manufactured actuation and transport,
including the cost of returning or lifting the ball. Tag systems are yet
another option with a physical FIFO burden. Compare against a real
tape-cell design before ranking physical complexity.

The follow-on `node compiled-counter.mjs` replaces the hypothetical
four-entry latch by the literal routing of six identical two-entry
primitive switches, whose local contract is verified in
[Lean](../lean/three-blind/README.md). The restored state of every
auxiliary is part of the observer assertion. The same 224 calls and three
cuts pass. The wrapper consumes zero local transits for normal INC,
16 for nonzero DEC, and 12 for both zero and overflow; total transits
also include the shared counter bank. This removes the **logical**
special four-entry part, not the geometric and energy cost of six
primitive bodies and their wires. General programmable caller return
and a full two-counter interpreter remain open.
