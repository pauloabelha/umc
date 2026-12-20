# Follow the marble: from a shared latch to a universal family

## Abstract
A marble-run computer worthy of a kit must make every memory change and
routing decision legible in the moving parts. We examine a repeatable
shared latch with a read-and-flip entrance and an independent flip-through
entrance. Two such parts implement an order-independent two-caller
test-and-flip operation at the level of exact routes. We prove the
boundary contract in Lean and use a separate bounded search to expose why
fresh resets and alternating calls can make the wrong return mechanism
look correct. We identify the remaining physical and formal obligations;
this is not a report of a mechanically working universal computer.

## 1. A branch that another entrance can change
Let a marble enter S. It takes exit S0 or S1 according to the
old state, then complements the latch. A marble entering T also complements
that latch but exits by T, independently of the old state. In both cases
the ball is the only token. There are no signals entering from the observer.
This is Ani et al.'s [toggle switch/toggle line, Fig. 3(e)](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf),
not a new universality gadget. The point is to test whether its mechanical
obligations can be made visible and reliable at kit scale.

## 2. Two callers without an alternating clock
Wire two copies A and B as in Fig. 15:

```text
caller A → B.T → A.S → A0 or A1
caller B → A.T → B.S → B0 or B1
```

Start at (b,b). In an A call, B moves first, so the midpoint is
(b,¬b). A's branch samples b, so the exit is Ab, and the final state
is (¬b,¬b). Swap component names for a B call. The output identifies
the caller and the old logical bit. Apply the same argument inductively
at each next public exit. Agreement of the two carriers is a boundary
invariant, not a property of arbitrary intermediate states. Starting
in disagreement cannot be repaired by repeated paired flips alone.
See `UMCFormal.call_contract`, `UMCFormal.calls_refine_ideal`,
and `UMCFormal.common_read_requires_coherence`.

The design replicates the storage of one bit. It is not a single physical
register shared by arbitrary routines. In the route simulator, the user
supplies the next public entry only after completion. There is no
physical in-flight return, power lift or scheduler implicit in this test.

## 3. A different problem: a single shared incrementer
After a common return merge, the caller must reside somewhere other
than the marble's incoming track. For one ideal increment bit M and one
caller latch, the bounded enumeration in the ledger considers arbitrary
fixed wires and repeated callers. The two-entry latch can fool a
fresh-reset validation but cannot serve this exact topology indefinitely.
A second flip-through entry is enough in this scope: A takes M then
branches on the initially clear caller bit; its branch's independent
flip-through clears it. B tags the bit before M and the same branch clears
it on the return. Four labeled wirings satisfy the search contract.
Neither this small impossibility result nor its witness generalizes to
unrestricted parts counts, geometry, or all encodings.

## 4. Toward a universal family
Ani et al., Cor. 2.10, gives an abstract compiler for deterministic
finite input/output gadgets from this repeatable two-state component.
Use a fixed universal one-tape interpreter, one compiled cell per tape
position, a cell state for its symbol, and a marble entry port for the
incoming machine state and direction. The local machine transition
writes the symbol and selects the neighbor's appropriate port, Halt,
or boundary Overflow. A finite successful source prefix uses finitely
many cells. A fixed finite board is not universal; it is the uniformly
extensible family that may simulate any finite prefix with enough cells.
The repository does not yet formalize this compiler, the initialization,
output decoding or the theorem that added blank cells preserve prefixes.

## 5. Where the physics enters
A moving ball must commit to the branch appropriate to the pre-actuation
state, drive a common bistable mechanism across its energy barrier,
and exit without dragging it back. Independent channels must not share
the ball's path simply because they share the latch. A negative control
keeps the blind channel traversable but removes its contact with the
latch; the next branch must then see the old state. Count geometry,
supports, crossings, lift and junction hardware separately. Bench
tolerances, settling, repeated return and physical reset remain tests,
not consequences of the proof.

The search witness is also a separate Lean construction. It uses one storage
bit and one *caller* bit, with three entrances on the caller latch. Both
callers reach storage M once, and the caller latch is clear at the next
boundary. Removing the A-side latch-clear continuation does not undo the
memory change; it produces an incomplete call. See
`UMCFormal.SharedIncrement.a_path`, `b_path`, and `arbitrary_calls`.

In the isolated contact experiment, four apparently successful coarse
trials failed at finer resolution. Disabling collision with the opposite
cam left the instrumented runs unchanged: the observed recross was
contact-free. This is a constraint on the next mechanical design, not
evidence that a different stop would necessarily fix the failure.

The capacity implication is now formalized independently of the missing
local compiler, as `UMCFormal.TapeCapacity.prefix_fits`. Given a legal
finite execution of a supplied deterministic tape table, its maximum
visited head address plus one is an explicit sufficient capacity. The
theorem does not build these cells from the marble primitives. It isolates
the remaining proof to a checked transition implementation, initialization
and decoding of a specific interpreter, and physical realizability.

The next forward paper reduction now has a local Lean check:
`UMCFormal.EdgeDuplicator.route` verifies both entries of Fig. 12, with
one traversal of the named payload and the auxiliary bit restored. The
cut lemmas and wrong-initialization witness qualify that contract. A
payload is explicitly a parameter here; composing the actual primitive
circuits and checking the resulting switch-plus-lines contract remain
separate work.

The first forward substitution is now explicit: four copies of the
primitive recover one read-and-flip entrance and two distinct flip-only
lines over one logical bit. The local theorem uses literal wires, not
a simulated macro call. The physical handoff still needs a different
argument: the orthogonal same-shaft vane selects the correct raised side,
but the fixed receipt at roughly 40 mm does not reach the moving pocket
at roughly 113 mm. A valid module must satisfy both contracts at once.

Duplicating one blind edge again produces three independent flip-only
lines using six copies of the original two-entry primitive. Route the
two read outcomes through different flip-only lines before going public:
this undoes the read's own change while preserving its result in the
selected path. The third blind line remains a distinct write-toggle
entrance. Both restoration and exact first exits are now checked in
Lean. An independent counter architecture demonstrates a concrete use
for all three lines: mark a caller, clear on a positive return, or clear
after reading the mark on overflow. Its bounded checked execution uses
the literal six-leaf wiring, not a richer latch primitive.

A concrete tape-cell instance now takes the current control as one of
two incoming lanes and retains the binary symbol in the same two payload
devices. One input reads nondestructively and routes via a fixed connector
depending on the old symbol; the other flips the symbol and selects a
fixed right connector. Its four transition cases and first public
boundaries are Lean-checked. This exhibit is not a universal table,
a compilation algorithm, or a physically connected tape yet, but it
closes the local gap for one supplied table rather than leaving every
cell as an assumed black box.

The first adjacent-cell experiment expands both cells to twelve
primitive states with literal inter-cell links. The executable check
matches sixteen local cases against an independent oracle. A single
fixed inter-cell wire change gives a feedback trace: write left, read
right, and return to change the same retained left storage without
initializing again. This is ideal routing and does not discharge the
physical transport obligation. The test array has a separate left trap
and commits a write before reporting right overflow; the capacity lemma
has different boundary conventions, so the results are joined only
on in-bounds transitions for now.

We now have a pinned candidate rather than an unnamed universal target.
Minsky's published seven-state/four-symbol machine reproduces his finite
tag-encoding example through its halt. Its terminal behavior makes a
naive final-content decoder unsound, so our admission gate includes the
published terminal-alphabet correction and independent output checking.
The cell translation must cover the full 28-case table and up to nine
direction/state continuation combinations, including signed tape. The
two-cell binary witness cannot substitute for that compilation.

A bounded terminal-decoding screen now matches the independently executed
tag outputs for three finite protected programs, while matched corruption
changes all three. We report the decoder for the observed stopped-tape
format only, not a proof over arbitrary source programs. On the mechanics
side, a fixed lateral chute with empty clearance did not keep the marble
inside the moving pocket. Both boundary failures remain material to the
meaning of a run: stopping is not sufficient if the data were lost, and
touching a receiver is not sufficient if the marble escapes.

The first actual interpreter state is now routed by the primitive:
the four q2 arcs compile to 34 sites and 102 fixed wires. The port-level
runner does not consult the interpreter table during a traversal; an
independent oracle and a wire cut test the resulting outputs and bits.
This meaningful cost baseline argues against judging the smallest toy
solely by the count of logical control states. The next proof must
allow another control state to access the same stored symbol, not a
private clone of that symbol.

The same static method now compiles one complete seven-control/four-symbol
Minsky cell. It costs 1,666 copies of one primitive and 4,998 wires,
before any crossing, lift, support or return infrastructure. We retain
it as a checked construction and reject it as a practical kit baseline;
it does not bound the best implementation. Separately, correcting a
backend density default changed the actual delivery experiment from
zero flips to 54 of 54 with the intact jaws, without addressing passive
release. Construction, cost, and qualified mechanical operation are
three distinct claims.

A finite flat array now runs Minsky's published example through the
actual ideal primitive graph: 1,929 reference moves and a halt, exact
final projected tape, 2,073,948 leaf passages. The board uses 121,618
instances and 364,854 fixed wires before transport hardware, a clear
negative for this design as a buildable kit. A matched physical test on
the correct-density marble succeeded through arrival, flip and extractor
contact, but none of 54 balls left the pocket. These two results identify
different remaining barriers: cost of a verified logical family and
completion of the mechanical cycle.

Mechanically coupling addresses rather than duplicating storage is a
distinct proposal, not a reduction to two total physical parts. The
same cell table can be expressed with two shared shaft detents, 21
selector stations, 10 actuator stations and 52 logical output routes.
The route-level behavior agrees, but this proposal transfers the burden
to synchronized mechanics, actuation margin and spatial routing.
A separated two-station shared-shaft experiment is needed before the
part count means anything physically.

The protected-output case also runs through the fixed primitive array:
the bounded decoder returns C from the actual terminal tape, not from
the observer. This is stronger than a halt-only demonstration and just
as plainly not a kit candidate at 448,154 primitive sites. In the
compact direction, a dynamic rigid shaft has supported two independent
local collision reads without a state reset. The physical evidence
stops before remote actuation and a subsequent unloaded read.

The cell result is now kernel checked on the literal graph rather than
inferred from executions. All twenty-eight rows reach their first
public exit within 1,500 primitive visits and end with the specified
assignment of all 1,666 retained bits. A separate locality lemma
permits the last output wire to be a fixed adjacent-cell entrance
without altering prior internal work or another cell's memory. The
physical transport and the uniform finite-prefix proof are distinct
next obligations.

The verified scope now extends beyond local arcs. For any finite signed
prefix of the specified Minsky interpreter from a ready encoded tape,
a sufficiently large ideal board has a matching primitive run with the
same tape projection and a bounded positive cost per source transition.
Adding blank capacity outside the finite inscription preserves that
prefix. Stops and both signed overflows have distinct fixed sinks. The
universal input and output reductions remain outside the current Lean
development; the ideal theorem is conditional on the supplied inscription.
The physical work has separately recovered the historical through-going
gravity T-gate as a credible alternative to a pocket. It must now gain
a second independent entrance without losing passive release.

The abstract final pass has a separate kernel-checked result: from a
well-formed terminal inscription with the two sentinels and terminal
padding, it halts after a specified number of pair steps. The strict
pair decoder round-trips paired logical symbols. Unpaired data and
deduplication yield counterexamples. This does not establish that every
literal Minsky halt tape satisfies the hypothesis. On the mechanical
side, a cheek-crossing blind axle has failed the registered preflight.
Apertures removed the observed stall, not the contact-gate failure;
doubling their width did not qualify that geometry.

Moving both whole inner cheeks out of the inter-rotor gap clears both
empty swings with the unchanged rule. Yet four actual incoming marbles
all flip and escape, in both coupled and split variants. Free motion and
retained bit transitions are not a through-going mechanical contract.

A local bridge to the actual Minsky machine is now checked separately.
A q3 scan of n contiguous `y` marks ending just before a zero reaches
a real halt after n moves without altering the tape. The `A` row
instead leaves q3. This protects output that is already correctly
written; it is not a proof that a general run wrote it correctly.

Adding only two offset guides to the exterior geometry preserves both
empty sweeps and restores 32/32 read passages. A blind arrival toggles
the read rocker in the coupled arrangement and not in the disengaged
control. All eight blind arrivals escape after reaching the collector;
none reaches its output. State change and usable output are separate
experimental gates.

The next matched test identified the missing transport operation: the
collector slope was uphill to its supposed outlet. Reversing only its
pitch yields a nominal two-port collision witness. All 52 loaded calls
pass, including 12 blind exits and eight follow-on reads; uncoupling
removes the blind effect on the shared bit without blocking its outlet.
Four separate unloaded three-second holds pass. The mechanism is
physically simulated, the protocol's reentry is externally staged,
and neither a tolerance envelope nor autonomous recirculation follows.

A frozen nine-point screen (three inlet offsets and three launch
speeds) keeps the nominal geometry and gate fixed. It reproduces the
nominal receipt and completes all 468 loaded calls. It strengthens
the staged collision witness only, and does not certify a continuous
tolerance region, manufactured dimensions, or the return.

In a distinct one-case test, the blind path passively delivers the
same marble into the powered ferry and up to its outlet. The disconnected
control still exits the blind path but cannot lift. At that top outlet
the marble is still about 119 mm below its starting center height, and
the mirrored blind lane is outside that intake. Geometric compatibility
with one ferry is not a returning circuit.

With a second unmodified ferry at the opposite blind lane, both nominal
initial detents now feed and lift the same marble out of their own
ferry. Removing both ferries retains both blind exits and eliminates
both lifts. These are duplicated physical routes, not a shared
elevator or a way to remember a caller after a merge. The two motors
run continuously on the original drive schedule; neither decides
which route the marble takes.

The tandem case reveals that a geometry check and a working handoff
are different claims. The clearanced but unbridged join stops the
ball between two floor edges. In one frozen nominal condition,
the same marble reaches a second rotor and its upper exit only
with a collision-enabled plate, not with the plate absent or its
identical geometry configured as a sensor. Its upper exit remains
59.583 mm below its original center height. The plate's minimum
nominal fixed-body clearance is about 0.049 mm, not a manufacturing
tolerance. See the [paired experiment](tandem-plate-contact/README.md).

### Where the source correspondence currently breaks

Four effectively encoded singleton words for the same fixed tag program,
including its halt letter, reach a q2 configuration with a blank forward
ray after 4, 40, 182 and 252 table moves. The blank transition writes a mark
and moves right in q2, so it preserves that invariant indefinitely.
`UMC.BlankRay.visit_blank` proves the recurrence in Lean, and the
[replay](tag-terminal-encoding/README.md) checks table agreement and the
finite entry certificates separately. On a finite array with enough room
for the entry prefix, this continuation reaches capacity, not acceptance.
A uniform construction must account for short source words explicitly or
justify a universal source encoding that never enters this boundary.

The historical write-zero/right construction provides a candidate
reachable domain. At source level, `MinskyParity.fullFirstPass` proves
that A a^(2n+1) B b^(2m+1) reaches C c^(4n+1) S s^m after n+m+2 tag
steps, for arbitrary nonnegative n and m. The run relation certifies
every deletion can take two symbols; the exit has length at least three.
This [first-pass lemma](minsky-parity-induction/README.md) neither assumes
a singleton can halt nor establishes the remainder of the compiler.

The source-level scope extends to parity separation:
`firstThenSecondEven` and `firstThenSecondOdd` in
[Phase2.lean](minsky-parity-second/Phase2.lean) compose the first two
passes for arbitrary counters. The resulting odd queue begins with
`D1 D0`; the even queue has only `D0` before the same suffix. The
final selection pass and its correspondence with pinned-table execution
remain separate obligations.

`fullWriteRightEven` and `fullWriteRightOdd` in
[Phase3.lean](minsky-parity-third/Phase3.lean) now complete the third
(source selection) pass for this one instruction. Write the right
counter as 2k+p. The three passes re-enter at
A_p a_p^(4n+1) B_p b_p^(2k+1) in exactly 5n+4k+p+6 tag steps, with
at least two symbols at each deletion. This narrow source theorem
does not close either the general compiler or the interpreter-to-parts
correspondence.

The historical write-one alternative changes the first production to
emit Cccc instead of Cc. `fullWriteOneRightEven` and
`fullWriteOneRightOdd` in [WriteOne.lean](next-instruction/WriteOne.lean)
prove the transformed source instructions. The decoded left counter
is one larger than for write-zero, independently of the parity read
on the right, with exactly two additional tag steps. These are separate
rule fixtures, not a linked program.

A [fixed two-instruction fixture](linked-writes/README.md) puts both
rightward writes in one encoded rule table. The read parity of the
first instruction picks the next label; editing that label before
encoding exchanges the selected instruction on the same input. The
pinned 7×4 table agrees with the literal source at 39 positive
checkpoints. These are finite runs bounded by second re-entry; no
halting or universality theorem follows.

A [terminal extension](linked-halt/README.md) tests the same linked
writes with real halt, finite-capacity control, and distinct decoded
outputs. The first alphabet order exhausted the experimental step
allowance; a prospectively frozen order placing terminal symbols first
reaches the actual undefined table entry for both inputs. Those are
different inscriptions of one source program, not equal-cost
realizations and not an isolation of any one code-length effect.
Independently, [leftward motion](left-instruction/README.md) follows
for right-first encoding, but ordinary continuation relabeling does not
exchange the variable-length tape blocks at a direction change.
