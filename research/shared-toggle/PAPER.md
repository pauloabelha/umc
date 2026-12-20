# Follow the marble: building computation from a shared latch

## Abstract

A marble computer should make its decisions visible: a reader should be
able to follow the ball and point to the part that remembers a bit. We
begin with a two-entrance latch, show how two copies answer repeated
callers without confusing their return paths, and identify the boundary
invariant that lets us reuse the assembly. We then distinguish three
results: proofs about ideal routes, collision trials with a staged
marble, and the still open demonstration of a working kit. The ideal
routes implement the individual transitions of a fixed tape interpreter.
A separate run of that interpreter halts on two inputs with different
decoded outputs. Neither result establishes a physically universal
marble computer.

## 1. One part: branch on the old bit

Imagine a marble approaching a fork with a latch in state 0. It takes
the 0 exit, then leaves the latch in state 1. Now imagine a second
entrance. A marble entering there also turns the latch over, but it
leaves by its own exit regardless of the state. There is only one
stored bit: using the second entrance changes what the first one
will read next.

| Entrance | Exit if the latch starts at 0 | Exit if it starts at 1 | State at exit |
| --- | --- | --- | --- |
| S, read and flip | S0 | S1 | Complement of the entry state |
| T, flip through | T-out | T-out | Complement of the entry state |

This table is the ideal contract, not an exploded mechanical view. It
specifies Ani et al.'s [toggle switch/toggle line, Fig. 3(e)](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf).
The exit from S must record the *old* bit. In a mechanism the ball
must therefore commit to a branch before the latch changes which branch
an arriving ball would take. Both entrances must then change the same
retained state and release the ball. No observer may select the exit or
restore the latch. The four ideal cases are given by
[`UMCFormal.primitive`](lean/UMCFormal.lean).

## 2. Two parts: return to the caller

A caller needs two answers: which bit was read, and where its own
execution should resume. A common exit could lose the second answer.
Instead, take two copies of the latch, A and B. Each caller passes
through the *other* latch blindly, then reads its *own* latch:

```text
caller A ── B.T ── A.S ── A0 or A1
caller B ── A.T ── B.S ── B0 or B1
```

Initialize both latches to the same value. Follow three calls, starting
from zero:

| Call | Entry state (A,B) | After the other latch flips | Exit | State at exit |
| --- | --- | --- | --- | --- |
| A | (0,0) | (0,1) | A0 | (1,1) |
| A | (1,1) | (1,0) | A1 | (0,0) |
| B | (0,0) | (1,0) | B0 | (1,1) |

The first flip leaves the caller's latch untouched. The second
therefore branches on the common entry bit and restores agreement
at the exit, now on its complement. This is the invariant:
**the latches agree at public boundaries, not everywhere along the
route.** At the next call we can use the same argument without knowing
which caller came before. [`call_contract`](lean/UMCFormal.lean)
states the single transit; `calls_refine_ideal` uses the restored
agreement to compose any finite list of calls. The
[A,A,B trace](trace-AAB.json) lets a reader check the intermediate
events. Alternation alone would not test a repeated A. The
`cut_entry_stops` check instead removes an entry route and verifies
that the named entry cannot make even its first transition. The
next call in the list is staged at a public boundary; this theorem
does not return the same marble there.

The agreement represents one *logical* bit stored twice. It does not
give two callers a single physical storage element. To share one
incrementer, a different assembly stores the caller in a separate
latch before merging paths and clears it before return. In that
assembly, cutting the clearing continuation can leave the memory
changed without completing the call. This makes the distinction
between a local write and a completed instruction observable. See
[`SharedIncrement.arbitrary_calls` and `cut_g`](lean/SharedIncrement.lean).

## 3. Assemble one cell before claiming a tape

The next boundary is a tape-cell transaction. At entry, the marble's
port records the interpreter state and the cell retains its tape
symbol. On completion, the cell has made exactly the specified write
and the outgoing port reports the next machine action. A fixed
neighbor connection then takes the marble to the next cell. At a
finite boundary it may instead leave by a capacity exit. That exit
is not a halt instruction.

The [serialized cell](minsky-cell-lean/README.md) checks all 28
rows of Minsky's seven-state, four-symbol table.
The [signed-array proof](signed-prefix/README.md) composes those
transactions along finite prefixes that fit the supplied array.
This shows how local contracts become a tape execution in the ideal
route model. It does not show that every source program has a correct
encoding and decoder for this interpreter. The
[linked-program experiment](linked-halt/README.md) establishes a narrower
fact: one fixed inscription halts in the literal table for two inputs
and yields different decoded outputs; its short-memory control exits
by capacity instead. Nor does the large serialized cell establish a
toy-scale parts budget.

The proof obligation is not to fit an infinite tape on a table. It is
to give one uniform rule for extending a finite board with blank
cells, and to show that the extension does not change any prefix that
already fits. Ani et al.'s Corollary 2.10 supplies an ideal gadget
construction, not a lift or a kit. To use it here we still need a
uniform input and output correspondence with a universal source,
and a physical realization whose behavior satisfies the ideal
contracts.

On the source side, the [shared Lean kernel](clean-source-lean/README.md)
makes the entry and re-entry inscriptions explicit. For a rightward
write, let the stack counts be n and 2k+p, with p the bit we are
about to read, and let w be the bit written. The output counts are
2n+w and k, and p chooses the next headers. First transfer the old
current cell to the left stack with the new bit. Then separate the
parities of the right stack. Finally consume the selected branch
and return to a normal-form inscription. The two formal declarations
`UMC.SourceMacro.writeRightEven` and `writeRightOdd` check this
three-pass *source* trace. The symbol-level deletions are not
marble traversals or 7×4 interpreter moves.

## 4. The boundary between proof and build

| Layer | Established here | Not established by that result |
| --- | --- | --- |
| Exact route semantics | Repeated calls preserve the boundary invariant; serialized cell and finite-prefix results under stated hypotheses | Reliable collisions, autonomous transport, or a general source compiler |
| Literal interpreter | Two linked-program halts with distinct outputs, and an explicit capacity control | Execution of those inscriptions with moving marbles |
| Collision model | The [two-port tolerance screen](two-port-tolerance-next/README.md) tests loaded, externally staged entries and the shared retained state | End-to-end recirculation, manufacturing tolerance or a child-built kit |

Each component in a candidate build declares where it sits on the
three-dimensional lattice, which cells it occupies and where its
input and output frames attach. The [reader datum](lift-dock-envelope/README.md)
illustrates why this matters: the mating face is not the center of a
staged marble. Aligned frames establish a connection in the build;
capture and release still require collision evidence through it.

Each passage also takes time. The semantic tracker keeps one identity,
one owning component and an expected exit time while the token is
in flight; it reports the entry coordinate while inside, not an
interpolated physical path. The collision simulator tracks the body's
center at its integration steps. A claim about which internal lattice
cell a marble occupies requires a declared route through the component
and a correspondence between semantic stages and measured crossings.
It is not supplied by agreement at the two ports alone.

The first decisive mechanical composition is small: send the same
marble from the blind exit back to the reader, without reinserting it.
Its exit must report the bit that the blind entrance left there.
Interrupt that return path and check that the next read does not occur.
A motor may restore height, but it cannot supply the branch decision.
Only after that composition works can we test larger assemblies on
the same terms as the proof, following each marble from its entry to
the boundary where the next call can safely begin.

[The Minsky proof route](MINSKY-PROOF-ROUTE.md) identifies the two independent
proof obligations and the pinned output-preserving reference construction.

## Detailed results

The search witness is also a separate Lean construction. It uses one storage
bit and one *caller* bit, with three entrances on the caller latch. Both
callers reach storage M once, and the caller latch is clear at the next
boundary. Removing the A-side latch-clear continuation does not undo the
memory change; it produces an incomplete call. See
`UMCFormal.SharedIncrement.a_path`, `b_path`, and `arbitrary_calls`.

A different assembly gives both callers access to either of two bits.
Suppose the instruction is to set a bit to one and report its old value.
We can join the old-zero and old-one tracks, but only after saving
their difference: the marble leaves a one-hot caller/address mark and,
on the old-one route, toggles a separate value latch. At the shared
inlet, the payload is still untouched. The retained value, not the
incoming track, now determines whether the continuation touches memory.
The old-zero continuation follows the mark and sets the addressed bit;
the old-one continuation touches no payload. Both clear the auxiliary
state and return to the marked caller on its old-value exit.

The [literal Lean check](conditional-lean/README.md), including
`mergeInvariant`, `continuation` and `publicContract`, verifies this
argument for all sixteen request/word combinations of the 188-leaf
graph. It is a fixed conditional operation and not a programmable or
expandable memory. It neither proves that the Minsky interpreter can
start from every intended source inscription nor constructs a
mechanical realization of its tape.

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
