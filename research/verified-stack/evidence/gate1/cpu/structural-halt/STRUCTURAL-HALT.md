# Uniform structural HALT instruction, first CPU checkpoint

This is a strict first increment toward general CPU correctness, not
another trace-specific proof. `ROMReader` proves the actual four-site
Builder.reader(0) topology in an arbitrary existing graph frame,
unchanged full state, exactly four S + four L crossings, all seven
internal prefixes remain inside those four sites and never revisit
the original entry. `Decode` composes such actual reader stages.

`Marbly8Halt` checks actual graph slices without executing a program:
for each PC, four original opcode ROM readers whose zero-result wire
leads physically to the next reader or actual HALT. The reader slice
certificate is turned into a constructive arbitrary prefix/suffix frame
proof. It checks every traversed reader's eight inlets for other
observable PC entries, allowing only the first root. All 16 paths on
the exact 37,568-site graph passed executable Lean validation;
perturbing the second reader at PC7 rejected (no trace oracle).

The theorem `halt_checkpoint_uniform`: for ANY full retained state
of matching graph length in which these four actual opcode reader slices
are ready and carry zero, the next positive CPU checkpoint is actual
HALT after exactly 32 leaf visits, complete state unchanged, no earlier
PC boundary. This is stronger than concrete receipt validation. It
allows arbitrary unrelated RAM/register/helper states. The local ready
hypothesis is the explicit physical encoding of this instruction;
a separate uniform theorem deriving it from the canonical ROM loader
is not provided. `halt_native` gives exact literal receipt existence,
all admissible native schedules and arbitrary actual matching residue,
224 charged contacts balanced by initial/final helper return debt. All
axiom checks standard only, no sorry. Stock geometry not claimed.

To reproduce with prior-art oleans and these two newly compiled roots:

    node export-halt-path.mjs certificates/circuit.json certificates/layout.json halt-paths.json
    lean --run CheckMarbly8Halt.lean certificates/circuit.json certificates/layout.json halt-paths.json

`halt-paths.json` is only 791 bytes and contains actual site IDs, not
execution traces or memory answers. It can be regenerated from pinned
CPU graph and layout. Continue other opcodes by the same proof skeleton:
ROM decode -> real literal shared operation -> caller-return -> fixed PC.
