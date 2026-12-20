# Flattening the ideal two-counter dispatcher

This independent compiler takes a finite CM2 instruction list, two positive bank
widths and their initial words. It copies the archived counter's literal ladder
and six-leaf operation tag for each bank. For each instruction it copies the
32-leaf five-inlet caller tag from the archived conditional-writeback
constructor. For n instructions and bank widths a,b, it emits
32n + 12 + 2(a+b) single-bit leaves, each with one blind and two branch outlet
wires, and 4n + 8 named connector transitions. Port labels contain the entire
routing decision. The runner only flips the visited leaf and looks up its
outlet; it has no program, PC arithmetic, counter arithmetic or caller stack.
A tag miss or hit uses a direct wire, not another connector tick.

- `specimen.json` is a literal manifest for the two-instruction DEC A, 0;
  DEC A, 1 program, plus checkpoint and cut outcomes. A starts at 1, B at 1.
  The shared A.DEC inlet is called from sites **0, 0, 1**, in that order.
- `specimen.tsv` is the entire 406-tick trace, naming each input port, its
  old leaf bit (blank on connector rows), its actual outlet and the destination.
  There are 80 leaves, 240 leaf wires, 16 connector wires and 394 leaf visits.
  Checkpoints are PC 0 at 0 and 122, PC 1 at 242, and HALT at 406. The first
  return uses the positive lane; the next two use the zero lane. The idle B
  word and every non-payload leaf are unchanged at all checkpoints.
- `FlatWitness.lean` compares every leaf identity, blind/branch inlet, old
  bit and named connector against a passive observer of the independent Lean
  dispatcher, in three segments joined by the established `aaB_witness`.
  All three trace evaluations are kernel reductions with no axioms.
- Cut the outgoing blind wire `A/A0T`: the marble executes the first flip
  and lands at a distinct open terminal at tick 41. The two physical-model
  replicas of the low bit now disagree (0,1); there is no next instruction
  checkpoint. Cut the wire leaving the final zero-lane return
  `return/0/1`: the trace matches through tick 405; the last connector lands
  at an explicit cut terminal, never HALT. A cut names a missing destination,
  not a new stateful part.
- `sweep.json` checks 2,556 finite boards (every program of length 0–2,
  two bank widths each 1 or 2, all initial words, every target in the list or
  at its first absent address). The limit is 12 source instructions per board,
  not a decision about termination. All 8,914 displayed checkpoints match an
  independent arithmetic oracle; all available tag and bank leaf expectations
  are checked at each boundary, including the pending caller at capacity.

This establishes bounded comparisons of the compiled literal manifests and
the general construction algorithm. It is not a parameterized Lean proof of
the compiler. The abstract token occupies exactly one named inlet/connector
or terminal at a time; distinct leaf identities are checked on composition
and every wire lands on an existing port or a named terminal. This does not
prove spatial occupancy, any 3-D lattice embedding, passages at positive
clearance, autonomous elevation or collision-based execution.

## Reproduce

Requires Node.js, Python 3, and pinned Lean 4.24.0. From this folder:

```sh
node fixture.mjs json  | cmp specimen.json -
node fixture.mjs trace | cmp specimen.tsv -
node fixture.mjs lean  | cmp FlatWitness.lean -
node sweep.mjs         | cmp sweep.json -
lake build
```

The generated files are checked in; normal Lean builds need not invoke JS or
Python. `build.log` records clean compilation and the axiom audit.
