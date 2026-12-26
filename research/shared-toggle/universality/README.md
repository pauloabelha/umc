# One Marble, Two Proofs

A Lean 4.24.0 companion to *One Marble, Two Proofs — Turing universality for a line of binary switches*. The theorem concerns the ideal UMC with one token, deterministic fixed wiring and extensible storage. The circuit implements the same two-inlet switch in both constructions.

[Read the illustrated paper](UMC-Universality.pdf) · [TeX source](UMC-Universality.tex) ·
[Verification log](verification.log) · [Stock-parts analysis](../STOCK.md)

[Minimal theorem audit and independent direct build](MINIMAL-AUDIT.md).

## Reproduce the checks

Use Python 3.9 or later and Lean 4.24.0 on PATH. From this directory run

```sh
python3 verify.py --jobs 3 --examples
```

The full script builds the local Lean modules, including the paper proofs,
switch constructions and dependency audit, plus 38 historical sibling files pinned to
[revision 321bb4a](https://github.com/pauloabelha/umc/tree/321bb4a1b595c6152452d34c6d5195d9fde00478/research/shared-toggle).
The refactored generic trace and replay modules are checked against separate
reviewed hashes from the current checkout. The old verification log is historical.
For just the direct theorem, run `python3 verify_minimal.py`. The new direct
route has no fixed-interpreter imports. No mathlib, prebuilt project
objects or external Python packages are needed. For incremental proof
development run `lake build` here. The standalone verifier also accepts
`--repo /path/to/umc` or `--fetch` to read the unchanged pinned files from
GitHub; the two refactored sibling sources are supplied by the current checkout.

The verifier checks the SHA-256 digests of the pinned sources after normalizing line endings. It stages everything in an empty temporary directory, compiles with warnings as errors, and imports the results again in a generated audit module. The default is one worker. Omit `--examples` to skip just the five longer Python replays. The Lean examples, axiom audit, marker replay and fault check still run. The temporary build is removed after verification.

## Read the statements first

| Question | Start here |
| --- | --- |
| Is the graph fixed before we choose a machine? | `Full.lean` · `Seven.universal` |
| Does any successful finite interval give the whole result? | `Full.lean` · `Seven.finite_universal`, `Line.lean` · `Seven.window` |
| Can a nonhalting source falsely reach the sink? | `Line.lean` · `Seven.reflect`, `ExactMinsky.lean` · `Seven.reflect_program` |
| Can we dispense with the universal table? | `Direct.lean` · `Direct.terminal_exact`, `Direct.divergence`; `OneBarrelDirect.lean` · `pair_terminal_exact`, `pair_progress` |
| Are the switch count and timing real bounds? | `Footprint.lean` · `Direct.footprint`, `Design.lean` · `Direct.instruction_exact` |
| Can we compare the same small programs? | `Examples.lean` and `Writers.lean`, manuscript §15 |

The source machine has states in `Fin n`. A table entry is either a halt or a write, a move by one, and a next state. Its head is an integer and its tape maps integers to Booleans. A halt leaves the scanned symbol unchanged. `OrdinaryTape.lean` gives the ordinary semantics; `BinaryTape.lean` proves its representation by two natural numbers.

### 1. A single stored-program line

The fixed interpreter starts at cell 0, port 13. Initially, only a finite inscription differs from the uniform ready blank. Supply a radius covering the initial nonblank symbols. No bound on time, working space or output is supplied. The book is at negative addresses and the data start at zero. Each four-symbol cell uses 1,666 primitive switches.

1. `Binary.lean`, `BinaryTape.lean`, `Tag.lean`, `Drain.lean`, `CockeMachine.lean` and `Decode.lean` encode the two sides of the tape, implement both directions by positive sequences of tag deletions, and emit a paired answer.
2. `Book.lean`, `Paths.lean`, `Select.lean`, `Copy.lean`, `Finish.lean`, `Sound.lean` and `Interpret.lean` implement the interpreter on Minsky’s seven-state four-symbol table. This route uses Minsky’s Turing machine and the Cocke–Minsky tag construction. It does not invoke a two-counter-machine theorem.
3. The 28 upstream row proofs and the first-exit theorem connect that table to the actual wires. `Transfer.lean`, `Reflection.lean`, `Exact.lean`, `Unbounded.lean` and `Universality.lean` give the correspondence with both the infinite line and finite intervals. Overflow and halt are separate events.
4. `Origin.lean`, `ExactMinsky.lean` and `Line.lean` fix the launch and prove the reverse direction before looking at the output. Determinism forces every positive simulated prefix to belong to any proposed halting run.
5. `Codes.lean`, `Read.lean`, `UniversalRead.lean`, `Window.lean` and `Full.lean` recover the state, scanned bit and two binary integers encoding all other squares relative to the final head. The reader does not need the source table, its state count, the book length or the running time. The fixed representation discards absolute translation.

The result includes an exact equivalence for halting before decoding and an equivalence between nontermination and primitive paths of every finite length. Any halting computation fits on some finite interval and on all its extensions. There is no claim that one finite interval suffices for every input.

### 2. Direct compilation

The program now determines the repeated cell. Two ideas explain the wiring in §§13–14.

**Insight A. The marble forgets where it came from, so it leaves a mark.**
Each caller sets its own marker before the paths merge. On the way back,
the lane tells us which bit the marble found. The first marked position
tells us who asked. Finding the marker clears it for the next call.

**Insight B. Reading a switch is already a way of writing it.**
Reading a zero leaves a one. If the instruction wanted a one, the write
is complete. If it wanted a zero, a second visit restores it. The second
return lane reports a one, so the wiring can recover the original zero.
The same argument works with the bits exchanged. A halt uses two visits
and leaves the tape intact.

* `Flag.lean` and `Dispatch.lean` establish the local routes and exactly `25 + 10*i` visits for caller i.
* `Design.lean` proves an instruction in zero-based state q costs `25 + 20*q` visits for a changed bit and `60 + 40*q` for an unchanged bit, including a halt.
* `Footprint.lean` proves that every intermediate visit lies among `20*n + 1` numbered switch sites per square. The count excludes passive wiring, terminals and unused storage padding. Minimality is open.
* `Direct.lean` recovers absolute head, state and tape. `Writers.lean` proves the exact 225- and 170-visit examples, with the full terminal store.

### A second way to realize the switch

The [lane experiment](../transverse/README.md) uses the sideways position
of the marble to retain which approach it took across one rocker. The
rocker itself always performs an ordinary read and toggle.

* [Lanes.lean](Lanes.lean) proves that a rocker, a passive divider on
  each arm and fixed wires give exactly three moves per old step.
  `Lanes.boundary` reflects every return to a port. `Lanes.universal`
  transfers the fixed interpreter, `Lanes.finite_universal` handles finite
  builds and `Lanes.direct` transfers the direct compiler.
* [Bands.lean](Bands.lean) allows the landing to change on every passage.
  `Lanes.Bands.gap` characterizes the separation required by a threshold
  on each arm. `Lanes.Bands.universal` fixes those thresholds before the
  program, tape and disturbances are chosen.

These two additional modules refine the switch used throughout the
paper. They make no assertion about dimensions or stock VTech parts.

### One arm is enough

[Illustrated proof](../one-arm/One-Arm.pdf) · [Wiring and CPU trials](../one-arm/README.md)

* [OneArm.lean](OneArm.lean) gives two small circuits. Three toggles
  suffice if only the right track preserves the approach. Four suffice
  if the second approach always leaves the lever pointing right and
  exits on a private track. The first-exit checks include all helpers.
* [OneArmNetwork.lean](OneArmNetwork.lean) replaces every old site by
  the local wiring. The two fixed interpreters are
  `OneArm.Height.universal` and `OneArm.Reset.universal`.
  `OneArm.finite_universal` and `OneArm.direct` accept either circuit
  proof. The raw transition is one impact followed by its fixed wire.
  The theorem counts all impacts, including those inside unfinished calls.

### A single mouth with resident helpers

[After Left Comes Right](../relay/After-Left-Comes-Right.pdf) · [Wiring, replay and hardware tests](../relay/README.md)

* [Relay.lean](Relay.lean) follows one control marble and a private
  helper through two tipping barrels, four sorters and a single-inlet
  lever. Every allowed arrival order gives the required first exit.
* [RelayNetwork.lean](RelayNetwork.lean) permits helpers to return
  asynchronously. `MarbleRelay.project` proves the checkpoint equivalence
  with the original graph. `universal`, `finite_universal`, `extend` and
  `direct` transfer both constructions.
* [BatchSize.lean](BatchSize.lean) derives the required group size for
  an additive load law. [Distribution.lean](Distribution.lean) follows
  each helper through a bank of ordinary levers. [BatchRelay.lean](BatchRelay.lean)
  handles arbitrary positive group sizes and any release law satisfying
  the exact load table. `MarbleRelay.Batch.network` proves equality of the
  entire computation at call boundaries. `MarbleRelay.Batch.universal`
  specializes this result to the fixed interpreter.

The helper budget is additional to the travelling marble. These proofs
concern reliable discrete deliveries. The VTech hardware claim is open.

### One barrel, two meetings

[Illustrated proof](../one-barrel/Two-Meetings.pdf) · [Room wiring, stock tests and replay](../one-barrel/README.md)

* Start with `MarbleRelay.OneBarrel.meetings` in [OneBarrel.lean](OneBarrel.lean).
  One certificate identifies who turned the data lever, the order of
  the releases, the first exit and the exact cost. `reuse_cost` carries
  pending returns through a sequence of calls.
* [Load.lean](Load.lean) isolates the trigger law used in both barrel
  constructions. Its `three_loads` criterion assumes a monotone trigger
  depending only on counts.
* [OneBarrelSimulation.lean](OneBarrelSimulation.lean) projects every call to
  one ideal step. `agreement` compares whole visible traces even across
  devices. [OneBarrelDirect.lean](OneBarrelDirect.lean) proves direct raw terminal
  equivalence and progress; [OneBarrelFixed.lean](OneBarrelFixed.lean) separately
  specializes the fixed interpreter. The old network module reexports both.
* [Selector.lean](Selector.lean) and [SelectorFlow.lean](SelectorFlow.lean)
  send exactly one of any positive number of helpers to the phase
  lever. Every order takes exactly the same number of contacts.
  [OneBarrelBatch.lean](OneBarrelBatch.lean) proves
  `MarbleRelay.OneBarrel.Group.universal` and `Group.direct` under the
  specified load table. Its `additive` theorem chooses a suitable group
  before the program.
* [OneBarrelCapacity.lean](OneBarrelCapacity.lean) proves finite prefix
  capacity, distinguishes the two overflows from halt and specializes
  the direct theorem for a separate dependency audit.
* [Balance.lean](Balance.lean) shows why adding delay or storage to
  fixed sequences of outgoing routes cannot implement this interface
  in a finite room with bounded inventory.

These theorems use lossless, discrete component laws. A compatible
assembly of unmodified VTech parts remains to be established.

### What was checked

The current log covers 268 distinct declaration reports, including 256 required reports. The paper describes the original 156 reports before the lane extension. The 28 local arc proofs, five marker cases and fifteen local relay lemmas have no axiom dependencies. Only `propext` and `Quot.sound` are allowed elsewhere. The upstream native shortcut is excluded. The verifier also screens for unfinished proofs and custom axioms. The source screen supplements Lean’s own dependency reports.

`Deps.lean` examines declarations after compilation. The fixed statement reaches the serialized wiring and primitive step. The reference table named `oracle` enters its proof for comparison and is absent from the statement. The direct theorem reaches the direct marker and primitive step. Its proof uses none of the fixed graph, row certificates or Minsky-specific transition table. This is a syntactic dependency audit.

`audit.py` checks a separate transcription of the printed table, runs all 28 cases, and reproduces the single missed visit in §4. `flag_audit.py` independently traces all five marker cases. `examples.py` replays the short hand-written tag programs of §16. These checks are independent of the Lean proof terms. The larger compiled examples in §15 are established by theorem applications, with the book lengths computed separately.

The proof starts from a deterministic binary Turing machine. It establishes universality by explicit simulation. There is no assumption of a pre-existing universal interpreter in the proofs. It does not formalize the Church–Turing thesis, benchmark physical feasibility or establish priority. `Passage.lean` proves a sufficient condition for a physical refinement. A fabricated mechanism would still have to satisfy it.

### Connection to the simulator

The separate [port theorem](../lean/Ports.lean) identifies each numbered
graph step with the two-inlet latch. The [JavaScript tests](../../../tests/universality.test.js)
use the simulator's route model to check both input orders and all five
marker calls, reading the wiring directly from `Flag.lean`. The tests cover
the local contract. They do not execute the complete interpreter in physics.
See [STOCK.md](../STOCK.md) for the limits of networks of independent gates.

## Typeset the paper

The figures are embedded TikZ drawings. Install the packages in the preamble and use XeLaTeX twice. The supplied PDF used IBM Plex Sans and DM Mono with Latin Modern. Font substitution may change pagination.

```sh
xelatex UMC-Universality.tex
xelatex UMC-Universality.tex
```
