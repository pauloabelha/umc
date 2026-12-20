# UMC overnight research ledger · 2026-12-20

Base: `15acd04af8b08935445ec867f56fbfa06d958d6a`. Constitution read
first. No hardware trial conducted. This branch does not reactivate
withdrawn demonstration screens.

| Gate | Finding | Evidence / limitation |
|---|---|---|
| Historical audit | Public demo narrowed to elementary parts and return loop in `13c1fc6`. | Historical 51-instruction CPU/GPU trace forced A/B calls. An alternating return is wrong for AA or BB; the test cannot establish a general caller contract. |
| Prior art | Fig. 3(e) supplies exactly the candidate. Cor. 2.10 applies in the ideal gadget model. | [Final TCS paper](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf); Fig. 15 is the two-copy construction reproduced here. |
| Exact route | Paired switch/line composition returns via caller and old bit; both copies end flipped. | Test both initial states; AA, AB, BA, BB plus a mixed sequence and directed cuts. Virtual frames only; physical backend explicitly unsupported. |
| Lean | Local contract, arbitrary sequences, required coherent entry, cut entrance. | See [Lean README](lean/README.md) and [build receipt](lean/build.log). All 254 CSV rows match the actual route engine for caller words of length 0–6, including both initial states. Does not prove full universality. |
| Exhaustive local search | One ideal increment bit with one caller latch. 0/78,125 branch + one blind flip wirings support all reachable calls; 2 pass only fresh reset. One further blind entrance yields 4/1,679,616. | [Search](search/return-search.mjs), [raw results](search/results.jsonl). Fixed mappings, one increment passage, both initial bits, cycles rejected. Complete only for the declared family. |
| Mechanics | Single captured rocker, separate branch and flip-only passages. | [Concept and rejection plan](mechanics/README.md). Rapier contact screen grants the selected throat: baseline 8/36, 16/36, 16/36 at 480/960/1920 Hz; exploratory damping 32/36, 36/36, 32/36. The fine step exposes four double reversals. Across both runs the 24 no-cam controls do not cross. No full gate or hardware demonstrated. |
| Independent criticism | Agreement is an initialization/return obligation; copies do not confer recovery from interrupted calls. | [Referee note](referee.md). |

Reproduce exact route and regression with `npm ci`, `npm test`,
`npm run build`; search with `node research/shared-toggle/search/return-search.mjs`.
For search completeness, all source and output ports map independently to
declared inputs or absorbing exits. Dangling edges cannot recover a reachable
failure, and any successful partial map can be completed on unused edges.
The repeated-call checker explores every reachable boundary state, from both
initial M bits and clear caller state. No geometry or symmetrization is used.

## Prioritized queue
1. Prioritize contact, not a full board. Lock a single-body four-transition
   gate: both entrances × both bit states, sequential calls without resetting,
   and readable capture before flip. Add intact channel / disconnected latch
   negative control and report every attempt.
2. Compare that candidate with a three-entry latch or the two-copy construction
   at equal task contracts; count full transport, reset and joules/lift needs,
   not merely gates. A noiseless ideal route win cannot settle the comparison.
3. Formalize a next constructive reduction from the paired primitive to the
   compiler, preserving explicit ports, finite progress and capacity.

## Second cycle: what caused the recross, and what can share one bit?
- At 960 Hz the four selected centered high-speed cases pass; at 1920 Hz all
  four recross about 24 ms after the last solver contact. Making the
  opposite cam a sensor preserves inertia and leaves the recorded trajectories
  unchanged. At fine resolution, energy at separation was 13.20 µJ versus
  10.74 µJ in the model barrier. The opposite cam did not cause these failures.
  The joint stop versus continued contact with the original cam is unresolved.
  See [trace protocol](mechanics/diagnostic/README.md).
- Lean now separately verifies the search witness with real shared abstract
  storage: exactly three primitive transits for either caller, one M flip,
  correct return, and cleared caller latch for any sequence. Cutting C0→G
  stops A after M changed and C set the latch; B still works from a clean
  boundary. [Proof and audit](lean/SharedIncrement.lean). This is not the
  two-copy Fig. 15 implementation and not an N-bit incrementer.

## Third cycle: capture and stop, tested separately
- A **fixed** vane selects the correct side and clears the physical splitter
  at both resolutions. 36/36 successes across state, speed and offset,
  versus 0/36 with vane removed. This does not establish retention through a
  selector impact or capture-before-actuation on a moving bit.
  [Executable and all trials](mechanics/capture/README.md).
- A hard stop is not necessary for reversal in this isolated model: with the
  stop the four mirrored cases pass 4/4, 0/4, 4/4 at 960, 1920, 3840 Hz;
  without the stop all 12 recross. The changing outcome under smaller steps
  blocks qualification of this rocker. Removal can change contact geometry;
  this is not evidence that stop dynamics never contribute.
  [Protocol and all trial summaries](mechanics/stop/README.md).
- Next: a dynamic vane and cam on one passive carrier; check geometric capture
  strictly before first cam contact and that both entries leave a reused,
  settled bit. Retain the fixed-vane and no-cam controls.

## Fourth cycle: passive moving selector, no cam
A passive revolute carrier rather than a fixed vane selected the old
side in 36/36 Rapier trials at 960/1920 Hz without crossing its center;
36/36 non-colliding-vane controls hit the splitter and none passed.
This tests old-state retention under that selector contact only. The
chosen inertia and passive detent must coexist with a cam that can
actually flip the same carrier. [Diagnostic](mechanics/capture-moving/README.md).

## Fifth cycle: first coupled geometry fails
A moving vane and four cam pads were mounted on one body. In all 72
enabled runs a marble reached a cam; **none** crossed the midpoint of
the latch. S still cleared in all 36 enabled trials, but at 1920 Hz two
contacts were one simulation sample (~0.52 ms) too early relative to full
clearance. All 144 receipts, including sensor controls, are reproducible.
T is a mirrored actuation probe, not yet a genuinely shared blind entry.
No repeat-call test passed the first-call gate.
[Coupled test](mechanics/capture-coupled/README.md).
Next redesign torque transfer and delay contact geometrically; do not
hide timing with a coarser solver step or lower the acceptance criteria.

## Sixth cycle: state-independent entrance contact, no actuation
A centered test launch can make contact with opposed cam faces from either
initial state without preselecting the launch. Across both resolutions,
36/36 T runs contacted a cam but 0/36 flipped. Largest directed advance
35 microradians on this geometry. This is not an independent exit or a
qualified lane. The S ordering failures remain. The next architecture
should use sustained work (a guided pocket or tappet), not a harder
version of the same fleeting collision. [Executable and raw cases](mechanics/capture-centered/README.md).

## Seventh cycle: sustained weight flips, but is not released
A gravity-fed load on a visible U-pocket drove the common rocker across
midpoint once in 18/18 trials (both states, all offsets, 960/1920/3840 Hz).
A non-colliding bottom failed 18/18. The test starts with a marble in the
raised pocket. It remains captive and in contact, so no passive egress,
unloaded retention, or repeatability has been demonstrated. This is a
different actuation subassembly, not an improved score from the failed
cam geometry. [Executable witness and controls](mechanics/sustained-pocket/README.md).
Next: passive interception and release after midpoint, then ensure the
unloaded latch holds and the same fixed input can be used again.

## Eighth cycle: first extractor collides with the pocket itself
The fixed finger met the moving pocket at the first solver step in
18/18 enabled trials. None flipped or released after a completed flip.
Sensor finger controls all flipped and kept the marble captive. The test
rejects this placement, not passive extraction in general. Check the
empty swept part before adding the ball in the next experiment.
[Executable, protocol, full results](mechanics/pocket-release/README.md).

## Ninth cycle: passive release leaves the new bit unloaded
Slot the pocket across its axis. Fixed fingers in the gap reach the
marble but not the rails. Clearance certificate 2.5 mm nominal,
2.485 mm conservative sampled sweep, no arm/finger solver contacts.
The fingers meet the marble strictly after the flip. 16/18 released
and stayed settled without the marble; two fine-rate offset trials
remained captive. Non-colliding finger controls: 0/18 release; all flip.
This is a single-operation collision witness, not a ready component:
starts preloaded, no common entrance or exit track, and two failures
prevent qualification. [Evidence](mechanics/pocket-clearance/README.md).

## Formal capacity bridge (parallel)
Lean proves `prefix_fits` for a supplied deterministic tape table:
any finite legal trace projects to every board past its finite maximum
head position. Halt and right-end overflow are distinct; unrelated cells
are preserved. This is a **table-level** theorem, not a physical cell
compiler or a chosen universal interpreter. See [scope and replay](lean/tape/README.md).

## Tenth cycle: directed exit guide fails the clearance control
On 180 runs including fresh longitudinal and axial offsets, the active
guide's raw release-and-hold counts are 15/30, 27/30, 30/30 at
960/1920/3840 Hz. Every active case has arm/guide solver contact on the
first step, long before intended ball touch, so **zero pass the
preregistered geometry gate**. Do not credit the apparent 3840 Hz win.
Next qualify the empty articulated carrier against the guide before
collecting loaded runs. [All results](mechanics/pocket-guide/README.md).

## Eleventh cycle: fit repaired, release still short
A wider 14 mm slot gives 2.689 mm nominal clearance for the guide.
All six driven **empty test-only** sweeps traverse the required angle
without solver contact. The loaded runs add no hinge drive. On the unchanged
held-out grid, 21/30, 24/30, 24/30 release and settle unloaded at the
three resolutions. None of the matched sensor controls released.
There are no arm/guide contacts in any of these cases. All 21 failures
are retained balls, not incorrect flips. Thus the fit correction is
a real improvement, but neither reliability nor a common inlet has
been demonstrated. [Raw grid and limits](mechanics/pocket-guide-wide/README.md).

## Next forward step from Ani: Fig. 12
The new Lean wiring verifies an **edge duplicator**: call a one-output
payload once, return to the right caller, and restore its auxiliary bit.
It includes the first-intermediate and cut contracts and a counterexample
for mismatched initialization. These results are axiom-free in their
ideal route model. Fig. 16 is a reverse reduction and is not assumed to be
a forward compiler. [Exact declaration scope](lean/fig12/README.md).

## Independent competitors
- [Turing Tumble](https://www.upperstory.com/en/turingtumble/): use the
  visible modular mechanics and gear-bit coupling as product precedents.
  A supply of sequentially released marbles is not the same obligation as
  one control marble returning under UMC's current Constitution.
- [Cocke–Minsky tag system with deletion number two](https://dspace.mit.edu/entities/publication/a091b145-6630-437d-8333-367a19529665):
  read the head, discard two, append a symbol-dependent word. A fair
  implementation must charge for reading, maintaining FIFO order,
  variable-length append, capacity and separate halt. Do not hide those in
  a software queue. This remains a comparison architecture.
- Two-counter Minsky-style alternative: the first differentiating
  operation is in-place conditional decrement with unchanged zero and
  two separate exits. Compare with the old increment corridor under
  equal geometry and transport accounting. No pivot unless it removes
  a demonstrated obligation at lower kit cost.

## Twelfth cycle: one shaft reverses the selection
A straight vane was routing to the lower side, but the weight must load
the raised pocket. Rotate the vane 90 degrees relative to the shaft:
at the two detents +45 and −45, this swaps the effective line slopes
without a second bit or hidden linkage. A fixed-vane precedent and the
actual moving orthogonal vane both achieved 54/54 captures from one
matched input pose over three rates, versus 0/54 blocked controls for
each design. The moving vane never flipped. The catch wells were fixed;
an explicit interface to the moving pocket is still needed.
[Fixed](mechanics/raised-inlet/README.md) · [single shaft](mechanics/raised-orthogonal/README.md).

## Counter-alternative result (parallel)
Two paired gates per bank bit allow INC and DEC to share storage.
DEC from zero borrows across all bits then really reuses INC to restore
zero. Unwrapped zero DEC and overflow INC merge to the same terminal state
and port: no stateless wire can separate them. Adding a separate **ideal**
four-entrance caller latch recovers distinct exits; 224/224 calls and three
cut failures verified. This is a new compiler/part obligation, not a
complete two-counter machine. [Executable](counter/README.md).

## Thirteenth cycle: close a logical composition, reject another physical join
- The composition of Fig. 12 and Fig. 15 has **four actual primitives**
  and fixed wires. Lean verifies a branching entry, and **two**
  independently addressable flip-only entries, all operating on one
  logical bit and restoring auxiliary state. The branching entry uses
  two local steps, either blind line six, without earlier public exits.
  The transition theorem uses no axioms. No geometry claim.
  [Exact wiring](lean/fig12-15/README.md).
- Replacing the fixed catch wells with actual raised cups on the
  same shaft fails: 0/54 active captures. At cup-floor height the
  sphere lands 40–43 mm from center; the pocket floor center is
  113 mm out. The fixed wells did not represent that handoff.
  [Replay](mechanics/raised-direct-fit/README.md).

## Fourteenth cycle: one primitive vocabulary, no special caller latch
- Six copies of the original two-entry primitive yield one branching
  toggle plus three independent blind lines. Auxiliaries restore at
  first public exit (2/6/10 primitive transits by port).
  [Lean](lean/three-blind/README.md).
- Wire each read branch through its own blind line before exiting.
  Old 0 returns at 12 primitive steps, old 1 at 8, both preserving the
  bit; the remaining blind line flips it in 10. No interpreter or manual
  reset behind any path. [Lean](lean/nondestructive-read/README.md).
- Substitute the same six-body branch/three-line compiler for the
  counter's ideal wrapper. 224/224 interleaved calls and all three cut
  cases still pass; distinct zero and overflow with clean auxiliaries.
  This is a bounded reusable arithmetic bank with only one primitive
  *type*, not a universal programmable assembly.
  [Executable](counter/compiled-counter.mjs).

## Fifteenth cycle: concrete tape-cell transition
Two distinct incoming lanes encode the machine control. Each accesses the
same stored symbol through six copies of the basic switch/line, with
fixed outgoing connector identities for the next cell and control.
One control reads and can move either way without changing the symbol;
the other complements and exits right. All four combinations and their
first public boundaries are checked in Lean. This is a specific table,
not arbitrary table synthesis or two physically connected cells.
[Exact specification and transition proof](lean/tape-cell/README.md).

## Sixteenth cycle: two connected tape cells; write, return, write again
Twelve distinct primitive states and literal edges realize the original
two-cell table. Lean compares all 16 cases with an independent oracle.
A separately named one-wire variant shows a left-cell write, a right-cell
read, and return to change the *same* left cell without resetting.
The three next checkpoints are at 10, 22 and 32 primitive visits.
Left escape is a distinct trap; right overflow preserves the just-written
symbol, unlike the separate abstract capacity model's no-commit overflow.
Use the shared in-bounds semantics only until edge conventions are aligned.
[Two-cell proof and scope](lean/two-cell/README.md).

## Seventeenth cycle: pinned target interpreter, not yet admitted end-to-end
Transcribed Minsky's seven-state, four-symbol table from the primary
exposition and cross-checked by independent literature. Reproduced the
printed example's three tag checkpoints and 1,929-step halt, using
finite input on otherwise blank signed tape. The original halt may
consume part of the answer; **naive final output decoding is rejected**.
A published terminal-alphabet correction is the next test, not assumed.
This fixes an honest local compilation target: 28 cases and nine directed
continuations plus Halt, not two control ports and a binary symbol.
[Table, executable and decode gate](interpreter/README.md).

## Eighteenth cycle: preserved halt data and failed guided transfer
- Margenstern terminal-letter/padding construction tested against actual
  q3/0 stops for three finite tag programs. The bounded posthalt decoder
  agrees with the independent tag rule model on all three; a matched
  terminal-rewrite control changes all three outputs. The parser is
  specific to observed output shapes and does not prove arbitrary source
  compilation or halt equivalence. [Test](interpreter/terminal/README.md).
- A raised fixed chute reaches geometrically beyond the direct drop and
  passes all six articulated empty sweeps at the established length unit,
  but none of 54 active gravity drops stays in the raised moving cup.
  Some sensor controls catch by bypass, so the new guide is not useful as
  built. Default-scale early solver contacts and insufficient early sweep
  attempts remain archived. [Physics](mechanics/raised-transfer/README.md).
  Pause this layout; a separate fixed outlet that sheds horizontal
  velocity is a discriminating next candidate rather than sliding the
  same unqualified ramp again.

## Nineteenth cycle: real table arcs and transfer diagnosis
- All four symbol cases of **Minsky q2** now run through 34 instances of
  the original primitive, 102 literal fixed wires, 62–80 primitive
  transits per call. Sixteen sequential calls verify every retained bit;
  a literal cut fails. A separate audit checks the oracle against the
  pinned table and identical topology in all four initializations.
  This is one incoming state, not the seven-control cell.
  [Compiler and traces](q2-compiler/README.md).
- Opposed passive jaws reduce lateral velocity and reach the intended
  moving floor in 54/54 versus 18/54 with sensor jaws. The fixed-cup
  control is 54/54 vs 0/54. No moving trial passes the locked **center
  window**. In six instrumented trials the marble instead settled
  stably in a downhill corner. This is not evidence of escape or a
  verified next flip: centering, usable drive, and passive release
  require separate evidence. [Tests and correction](mechanics/capture-drop-min/README.md).

## Twentieth cycle: two shared controls and a physics integrity correction
- Literal configurable read/flip bus tested for five sizes. q2 and q3
  use the same two logical stored symbol bits (replicas are explicitly
  kept coherent), 144 sites, 432 fixed wires. All eight rows, 55
  interleaved/persistent calls and two inlet cuts verified.
  [Reusable bus, tests and cost](shared-bus/README.md).
- The source audit found a **1000× marble mass mismatch** between
  several diagnostic delivery experiments and the sustained-actuation
  model. Preserve the simulation results, but do not interpret their
  performance difference as an effect of the chute. See the
  [density audit](mechanics/DENSITY-AUDIT.md). Matched reruns on the
  same geometry are separate work; any protocol change remains labeled.

## Twenty-first cycle: a full interpreter cell in ideal routes; a flip by actual delivery
- A static seven-control/four-symbol Minsky cell executes all 28
  cases including halt. Same symbol storage is accessed by all controls;
  static layouts across initial symbols are identical. The route-only
  cost is **1,666 leaves and 4,998 wires per cell**, 832–1,434 leaf
  visits, with 916 for the halt transition. 132 observed calls and
  seven inlet cuts. This is a decisive practical negative for *this*
  design as a kit before charging layout/transport, not a lower bound.
  A connected array and universal-program interpretation have not yet
  been executed with this graph. [Full compiler and receipts](minsky-cell/README.md).
- At the same fixed geometry and input grid, declaring 1000 kg/m³
  instead of the backend's default 1 gives 54/54 intact deliveries
  with exactly one flip (0/54 with sensor jaws). Explicit 1 reproduces
  original implicit-density receipts byte-for-byte. This controls mass
  without altering the chute, not a favorable geometry retune.
  The marble remains loaded in all 54, no unloaded hold/reusable exit.
  [Density intervention](mechanics/corner-preload/README.md).

## Twenty-second cycle: full finite ideal execution; mechanical extraction fails
- **The actual fixed-wire ideal machine executes the published program.**
  A board of 73 cells (addresses −8..64) and 121,618 leaf sites,
  364,854 wires, runs 2,073,948 primitive passages. It matches all 1,930
  reference checkpoints (1,929 moves and halt), including final tape.
  Distinct overflows and a cut in the first inter-cell wire are tested
  separately. This finite run establishes no general compilation proof,
  physical construction or child-kit feasibility. Its size explicitly
  rejects this compiler as the practical design.
  [Array evaluator and all receipts](minsky-array/README.md).
- On real density, intact outlet + spherical finger gives correct
  floor, then exactly one flip, then finger contact, 54/54; but 0/54
  release and none demonstrates unloaded persistence. Empty geometry
  clears 6/6. Sensor extractor also gives 0/54 exits. This rejects
  the spherical extractor on the delivered assembly. Next compare a
  mechanically cam-opened support with passive closure rather than
  more arbitrary shifts of the sphere. [Joint test](mechanics/outlet-extractor/README.md).

## Twenty-third cycle: cost challenger and a failed empty actuation gate
- Replace logical replicas with two **proposed** mechanically coupled
  shaft detents. Direct indexed high/low routing matches all 132
  prior cases and seven inlet cuts. This still requires 21 keyed
  selector positions, 10 separately addressed actuator stations,
  and 52 routed outputs per cell, with 2–4 ideal bank contacts.
  The fixed-width and shaft estimates are not a proven layout.
  Does not yet demonstrate remote read, unloaded flip, torsion margin,
  reliable joints, crossed paths or a kit. [Cost decomposition](coupled-bank-cost/README.md).
- A genuinely pivoting lip, passively held and opened only by a
  fixed cam, fails the **empty** fixture gate. At all three rates,
  unintended contact and only 0.051–0.058 rad opening vs ≥0.25.
  Sensor controls stay closed. No trial with a marble was admitted.
  [The six cases](mechanics/cam-lip/README.md) count as a failed
  candidate, not a valid release.

## Twenty-fourth cycle: decode from the actual array; two physical readers
- The smallest protected terminal example ran to an actual q3/0 halt
  through 38,356,036 fixed-wire primitive visits. All 38,075 boundaries
  agree and the bounded decoder on the actual final tape returns C,
  matching an independent tag model. The prior source scan sizes the
  test board once, never supplies a next address at runtime. This used
  448,154 primitive sites and 1,344,462 functional wires, so it reinforces
  the cost negative and does not prove the general source compiler.
  [Exact run](minsky-array-terminal/README.md).
- Two independent local contact readers on one passive ideal rigid
  shaft produce the same answer in 24/24 paired calls with no reset.
  Disconnected shafts initialized oppositely produce opposite answers
  in 24/24 comparison runs; different inertia prevents treating that
  comparison as a stiffness measurement. The two ball launches were
  external and fixed by time. [Replay](mechanics/shared-shaft/README.md).
  This is a mechanically shared read-only bit in the model. It does not
  establish a near write, unloaded far read, circulation or torsional
  margins of a real shaft.

## A causal loaded write is visible at the other end of the shaft
A preloaded 3.054 g near-side ball, with only gravity and contact,
flips the shared shaft once. A second ball supplied at a fixed time
reads the complement at the far vane in all 6 mirrored/rate cases.
Two uncoupled shafts start equal; the same near writer still flips,
while the far reader returns the old bit in all 6 controls.
With the pocket bottom non-colliding neither far nor near changes.
The writing ball still touches the structure at 2.2 s. This establishes
physical transmission under load in the simulation, not an unloaded,
repeatable cell or a one-marble execution. [Matched cases](mechanics/shared-shaft-write/README.md).

## Twenty-fifth cycle: compact alternatives and a failed unloaded remote read
- A statically wired shared head returns from the addressed retained
  bit without an external address oracle. Ten ideal primitives, 32/32
  persistent two-address calls, four cut-return failures. The only
  command is fixed here. Preserving address and machine control
  through a data-specific return for arbitrary write-back is still
  open. The documented crossover calculation uses illustrative
  costs, not measured manufactured parts. [Cost probe](shared-head-cost/README.md).
- The common shaft with fixed extractor built from the axial-slot
  candidate clears geometry and flips, and the far end reads the
  new bit, but 0/6 coupled writers release. They remain loaded.
  The split response differs, with different inertia and no remote
  update. Do not count a correct far read as unloaded memory.
  [Replays and controls](mechanics/shared-shaft-unloaded/README.md).

## Twenty-sixth cycle: an inertia-only diagnostic reproduces retention
With the split writer geometry unchanged, a constant axial inertia
intervention matches the shared shaft (3.90607e−5 versus 2.62577e−5
kg·m², +48.8%). Release drops from 6/6 to 0/6, although every ball
still flips the rocker and reaches the extractor. The matched
moment delays the crossing and tip contact toward the shared times.
This is a simulator-only intervention, not a build prescription or
proof inertia is the sole cause. [Reproduction](mechanics/shaft-inertia/README.md).

## Twenty-seventh cycle: a lighter assembly helps release, not the full gate
A positive effective-density same-shape shaft changes axial moment
from 3.906e−5 to 3.306e−5 kg·m². Under held-out offsets and rates it
releases 10/18 versus 0/18 for the heavier geometry, but **0/18
pass** the full fixed 1.2 s read-and-settle criterion. An identical
trace-only replay finds the ten released writers settle unloaded
0.412–0.778 s after exit; eight never release by cutoff. A physical
dwell could address only the first deficit, and is not built. No
threshold, read time or control was changed to earn a pass. The
effective density choice is not a strength or manufacturing claim.
[Protocol and all outcomes](mechanics/shaft-light/README.md).

## Transport control: power is explicit, docking is not yet done
The existing stock-style CPU loop model passed two laps in 10.833 s.
Solver contacts include rotor contacts. A kinematically driven wheel
raises the ball 60 mm; this is not a passive loop or measured motor
efficiency. Separate writer-exit trajectories are mostly downward
whereas the tested ferry inlet has predominantly forward motion
(about 0.81 m/s). The stock-loop and writer ball sizes/masses also
differ; relative placement alone cannot justify a joined experiment.
A common lift has no memory of the path before a merge. Keep lanes
separate or encode the identity before merging. No writer integration
was attempted. [Replay and measured interfaces](mechanics/transport-audit/README.md).

## Twenty-eighth cycle: exact cell and fixed-neighbor handoff in Lean
All 28 transitions of the **literal** 1,666-site Minsky cell now pass
kernel reduction separately, with no axioms on individual cases.
The quantified cell contract uses Lean's standard propext and
Quot.sound, not the optional native compiler check. It checks the
first boundary within 1,500 leaf steps and exact final assignment of
every retained bit. Independent export verifies the same wires and
inlets and cross-checks ready-state bits and the 28-case fixture.
[Full audit](minsky-cell-lean/README.md).

A first-exit substitution theorem preserves every internal primitive
step under an exact wire embedding and changes only the source cell.
The prewired first output reaches the neighboring inlet or the correct
signed boundary terminal; right/left overflows are distinct from halt
and writes commit. An external three-cell comparison matches all
14,994 fixed destinations of the Python array. A uniform construction
and arbitrary-length finite-prefix induction are separate next proof
obligations. [Neighbor proof](fixed-neighbor/README.md).

Root reproduced both Lean audits, all 99 JavaScript tests, and local
Vite build (existing large-chunk warning). This confirms the software
suite, not actual construction or shipping readiness.

## Twenty-ninth cycle: expanding signed tape and a through-going gate baseline
- [Signed prefix](signed-prefix/README.md): Lean verifies that a
  sufficiently wide finite signed graph replays every finite prefix
  of the pinned Minsky program on a ready inscription, preserving the
  full tape projection. The clock is the sum of actual leaf steps,
  bounded by n and 1,500n for n completed moves. One can choose a
  finite capacity containing the finite inscription and observed
  prefix. Wider boards replay the same prefix, with new cells blank.
  Halt and signed overflows are distinct; writes commit on overflow.
  This closes **ideal finite-tape simulation conditional on input**
  rather than formalizing the external universal encoder/decoder.
- [Historical through-going T-gate](mechanics/t-gate-contact-audit/README.md):
  16/16 actual contact passages alternate without setting the hinge
  between them. The 5 g ball exits while the gravity-retained
  top-heavy rocker stays at its new stop. The external reentry
  fixture is acknowledged; this is one entrance and no shared
  blind actuator, physical kit, or closed-loop memory.

## Thirtieth cycle: output-decoding lemma and crossed-cheek rejection
- [Terminal pass](tag-final-pass/README.md): Lean verifies the abstract final
  paired-output scan, padding parity, exact halt count and strict decoding.
  It does not link every literal Minsky terminal tape to that invariant.
- [Axle overlap](t-gate-blind/README.md): the first keyed-side layout jams
  the original branch with an intersecting cheek. No blind success.
- [6 mm apertures](t-gate-blind-slotted/README.md): both sweeps travel to the
  expected stops, but fail the locked no-solver-contact gate. All observed
  solver distances are positive, with zero stored manifold-point normal
  impulses, which does not demonstrate obstruction in the perforated build.
- [12 mm matched apertures](t-gate-aperture-next/PROTOCOL.md): increasing
  nominal radial clearance by 3 mm alone again yields 0/2 against the same
  gate. No loaded trials. Stop widening these apertures; the next candidate
  should move the actuator outside the cheek envelope rather than tune
  the same geometry, and must first pass the same empty sweep.

Root reran the Lean audit and both original geometry receipts, the full
observer-only distance trace, and both matched aperture widths.

## Thirty-first cycle: exterior coupling clears the swing, loses the marble

The [open-gap prototype](t-gate-external-actuator/PROTOCOL.md) puts no fixed
cheek across the axle. The two empty sweeps pass the unchanged gate with
zero reported solver contacts. In the loaded gate the first branch trial
for each initial bit and coupled/split condition flips the rocker but
escapes with no output (0/4); none reaches the repeat-case or blind tests.
This separates clearance from guidance. At escape, z is 140.3–143.4 mm,
past the original rear cheek at z = 115 mm. That is consistent with
losing the original lateral guide, but the intervention changed
multiple cheek positions and does not isolate causality. The next design
must retain lateral guidance without occupying the rocker/axle swept
volume. A matched guide-only intervention should be frozen before use.
- [Actual q3 scan](terminal-bridge-next/README.md): a contiguous run of n
  `y` marks with a zero just to its left gives exactly n nonhalt moves
  and then a real halt, preserving the entire tape. The real `A` row
  instead leaves q3. Root checked against the same pinned table.
  Reaching this window with valid paired output remains unproved.

## Thirty-third cycle: restore the branch without reintroducing interference

Only adding two offset lateral guides to the otherwise identical exterior
prototype preserves both empty sweeps and restores 32/32 through-going
read branches. Original exterior control repeats exactly: 0/4. In the
blind-path trials, the coupled rocker flips 4/4 and in split controls 0/4,
but the marble escapes in all eight after touching the collector, never
reaching its independent output. BR and BBR stop at the first B. This is
a causal simulated witness for shared actuation and for guided read,
not for a complete two-port primitive. Retain the guide; investigate
the blind collector exit without changing the read qualification.
[Reproduction](t-gate-guide-isolation/README.md).
- [Algebraic cost search](bus-cost-next/README.md): varying symbol encodings
  and eligible two-write ordering with the same buses reduces 1,666 sites
  to 1,610 and 4,998 wires to 4,830. Independently rerun: all 132 fixture
  calls, all seven cuts and full stored-state checks. Aggregate transits
  drop 146,882→135,600 but worst rises 1,434→1,458. It is incremental,
  preserves the older verified and Lean-pinned graph, and is not a kit
  solution or a global lower bound.

## Thirty-fourth cycle: first complete nominal two-port collision witness

The collector was analytically uphill toward +z; negative rotation about
x mapped +z to +y. Reversing its slope and aligning the rails, with its
center, qualified rocker, and all output gates unchanged, preserved
the 2/2 empty sweeps and 32/32 qualification reads. All eight BR/BBR
words completed in both initial signs and both coupling conditions:
12/12 blind exits, 8/8 subsequent reads. Six coupled blind calls flip
the shared read bit; six split calls leave it unchanged. Independent
three-second unloaded hold runs pass 4/4 (no rocker recontacts).
Root reproduced all three receipts byte-identically and independently
checked expected port, contact ordering, and state for all 52 loaded
calls. [Reproduce](blind-collector-next/README.md).

Nominal collision witness only: the external fixture reintroduces the
same simulated ball but does not reset the mechanism. No qualified
return path, tolerance envelope, or manufactured kit. The next tests
are adverse incoming conditions and a genuine passive handoff to a
height-restoring return with no scheduling authority.

## Thirty-fifth cycle: frozen staged-inlet screen
A full 3×3 grid at 960 Hz varies x offset (−1, 0, +1 mm) and
+z insertion speed (0, .05, .10 m/s). All 468 loaded calls pass:
360 reads (including 72 subsequent readbacks) and 108 blind calls.
The shared read bit flips on all 54 coupled blind calls and stays
unchanged on all 54 split calls. All 18 repeated empty sweeps pass;
they are identical with no inserted ball and do not add tolerance
evidence. The nominal cell reproduces the earlier record exactly.
This is a discrete staged screen, not a continuous tolerance range,
hardware reliability, or autonomy. [Reproduce](two-port-tolerance-next/README.md).

## Thirty-sixth cycle: blind outlet docks to a powered ferry once
[Matched handoff](blind-return-dock/README.md): one nominal left/coupled
blind passage reaches the same mouth at 1.290625 s in both arms. One
unmodified powered ferry, turned and placed to match this approach,
contacts that same ball at 1.344792 s and delivers it at its top outlet
at 5.196875 s, with post-blind bit retained. Removing the ferry preserves
the earlier blind exit but removes lift and delivery. No reinjection.
Root reproduces the receipt byte-identically. Other initial bit approaches
a mirrored lane 635 mm away against a 76 mm intake. Top outlet COM is
still about 119 mm below starting COM: this is one handoff, not a
return. Do not count the motor as an interpreter.

## Thirty-seventh cycle: two independent first-stage lifts
Both nominal blind detents now reach a dedicated powered ferry crest
in a frozen matched trial; each hits only its intended rotor. No
reinsertion. The unloaded negative controls preserve the blind mouth
event at 1.290625 s and have no lift. Both rotor contacts begin at
1.344792 s; the two crest times are 5.195833 and 5.205208 s.
Root replay is byte-identical. Costs are two powered modules, 635.019 mm
between their origins, and 16 added simulator bodies, not a price or
power measurement. [Reproduce](mirrored-return/README.md).
- [Conditional height audit](lift-height-budget/README.md) reads the actual
  t-gate fixture and nominal contact receipt. First ferry port-to-port
  COM gain is 59.620 mm; remaining 119.163 mm. Crediting no more than
  60 mm per additional module and only non-rising connectors, one module
  is insufficient; two leave 0.837 mm allowance with nominal geometry,
  0.078 mm if observed gain repeats. Kinetic transfer could change
  the accounting and no minimum connector drop was measured. This
  explains why a direct stacked "closed loop" must not be declared.

## Thirty-eighth cycle: height-matched tandem pose rejected before contacts
The proposed second ferry exactly aligned to the incoming observed COM
fails the frozen nonpenetration preflight: four of 49 fixed collider
pairs overlap (normalized-axis gaps from −0.098 to −1.279 mm). Root checks
the static receipt exactly. The simulator does not physically repair
fixed-body overlap. No loaded run, no rotor test, no conclusion that
a physically spaced tandem is impossible.
[Reproduce](tandem-ferry-next/README.md).

## Thirty-ninth cycle: clearanced tandem does not make a usable handoff
The analytically spaced second ferry has 2.422 mm conservative separation
including rotor phase envelope. Both arms preserve blind mouth and first
rotor contact, and the first crest occurs within one tick of control.
The installed second inlet floor is contacted but its port is never
crossed, the second rotor is never contacted, and the ball has only
0.130 mm/s speed at 12 s near z=670.583 mm (port z=681 mm). The removed
arm crosses the virtual plane but falls; this is not a successful handoff.
Root reproduced both receipts. Exact cause of the arrested ball not
yet identified: first isolate the terminal contact pair and geometry
before designing a new connector. [Reproduce](tandem-spaced-next/README.md).

## Fortieth cycle: the tandem gap, and a frozen one-case bridge

The [unchanged stall observer](tandem-stall-contact/README.md) reports
both floor edges in all 480 terminal samples. The candidate bridge
spans the measured 21 mm gap. Its [original conservative gate](tandem-edge-bridge/README.md)
rejected it; no loaded run was made under that gate. The later
[prospective exact rotor-clearance check](tandem-exact-clearance/README.md)
admitted the same geometry, with only 0.049 mm minimum fixed-body
clearance. The same ball reaches a second rotor and its crest at
9.205208 s in the solid-plate arm; the absent and
[same-geometry sensor arms](tandem-plate-contact/README.md) both stall.
The sensor intervention establishes a need for collision-enabled
status in this run, not a measured support force: despite manifold
records, no sampled solver point was available for that pair. Root
replayed all four receipts byte-for-byte. The ball is still 59.583 mm
below the original center height. No return, continuous tolerance,
or toy-scale fit has been demonstrated.

## Forty-first cycle: third lift reaches the original height but fails qualification

The [frozen third-stage translation](third-ferry/README.md) clears the
modeled parts and produces an exploratory same-ball crest at 13.20625 s,
only 0.075 mm above the starting center height. No return to a reader
was attempted. Removing only the third plate eliminates third rotor
contact. However, the upstream second crest moved 3 ticks earlier with
the plate and 5 without it, beyond the prespecified one-tick window.
Neither arm qualifies. Replay and clearance receipts matched exactly.
Resolve the timing dependency with an observer and registered but
collision-isolated bodies, not retuning or widening the old gate.

## Forty-second cycle: added collisions are not needed for early timing drift

The [observer and isolation replay](third-timing-audit/README.md)
matches the original tandem prefix and both third-stage receipts.
Collision isolation keeps the original extra shapes and registration
but disables interaction. The earliest snapshot departure is exactly
reproduced with isolation: tick 4542 with plate and 5212 without.
The earliest sampled extra pair in the active runs is tick 8822.
Thus contact with added parts is not needed for the early drift;
the precise internal simulator mechanism remains open. The frozen
third-lift qualification is still a failure.

## Forty-third cycle: local memory can recover address and caller after a merge

A [fixed ideal read-and-invert circuit](addressed-writeback/README.md)
uses 72 literal shared-toggle sites and 216 wires. It restores the
read bit before the common continuation, recovers the address and
caller from retained tags, writes the inverse at the same address,
and returns to the appropriate caller. All 32 persistent requests
over four starting words pass, including repeated callers and
addresses. Cutting scan-to-write stops at the missing edge. The
operation is fixed: the old value need not persist beyond the merge,
and no programmable shared transition controller or physical route
has thereby been demonstrated.

## Forty-fourth cycle: a retained old value governs action after a merge

The [conditional addressed witness](conditional-writeback/README.md)
uses the same continuation inlet for both old values. On a request to
set one, old zero writes to the selected address; old one bypasses
the payload after the shared inlet. A separate retained latch carries
the old value across convergence. Both caller and old value are visible
at return. All 32 persistent calls pass; a capture-edge cut stops old
one while the matched old zero continues. It costs 188 literal sites,
564 wires and 148–308 transits per request. The first destructive-read
and observer failures remain archived. This is one fixed operation in
the ideal graph, not a programmable core or a collision run.

## Forty-fifth cycle: another identical lift does not fix assembly tolerance

[Static fourth-stage replay](fourth-return-preflight/README.md) matches
the frozen receipt. The translated outlet gains geometric height but
the old plate has only 0.04935 mm nominal clearance. Four of six
±0.50 mm axial plate placements overlap a neighboring floor, up to
0.44257 mm. No loaded run or return was attempted. The assembly
does not qualify; use a different seating mechanism or lift rather
than reporting the nominal elevation as a closed route.

## Forty-sixth cycle: relief cuts recover the axial static fit

[Relief-cut replay](keyed-relief-preflight/README.md) matched the frozen
receipt byte-for-byte. Keep the plate and shorten both adjacent fixed
floor lips by 1.25 mm. The old geometry passes 3/7 sampled axial placements;
the custom floor variant passes 7/7, with at least 0.17233 mm static
separation. The largest seam is 1.8 mm and the largest absolute height
step is 0.501 mm. A small level-seam sag is not evidence that a slow marble
can climb an uphill seam. Neither a mounting cradle, correlated tolerances,
the moving envelope, nor a loaded handoff has been qualified.

## Forty-seventh cycle: fixed-body clearance across combined shifts

[Continuous translation screen](relief-cube-preflight/README.md) reproduced
the frozen receipt exactly and uses the identical plate. On the unrelieved
floors all eight corners have a fixed-body intersection. With the relief,
each plate/box pair has a separating plane over the complete simultaneous
±0.50 mm translation cube, with a smallest floating-point lower bound of
0.08282 mm. The seam and height bounds did not worsen. This still assumes
no rotation or error in the other parts and proves neither moving-body
clearance nor a loaded handoff. No new physics run.

## Forty-eighth cycle: structural checkpoints for three source tag steps

[Exact checkpoint replay](tag-cycle-invariant/README.md) on the pinned
7×4 table, independent of the prior trace observer, matched the frozen
receipt. Starting with 1021, the first exact ready images decode to 21102,
1020, and 20102 at table ticks 1098, 1593, and 3183. Each restores the
program and clears the scratch interval, with a right-shifted queue.
The observer accepts a different well-formed queue, so checkpoint
recognition does not depend on the expected successor. This is a finite
nonterminal source-to-table witness, not the uniform invariant, general
halt decoder, a new Lean theorem, or a mechanical execution.

## Forty-ninth cycle: a drop-in seat clears the modeled ferry pair

[Seat preflight](relief-seat-preflight/README.md) reproduced the frozen
receipt exactly. The custom 8 mm square keel and 8.8 mm socket leave
±0.4 mm nominal horizontal play. A world-z projection bounds rotor
clearance continuously over the full drive phase; the seated assembly
keeps 53.541 mm to the two rotors and 0.08282 mm to adjacent fixed bodies
over the stated translation model. A deliberately placed intruder shares
the interior center of a rotor box at phase zero by construction. The
square does not enforce orientation; a hypothetical rigid datum does not
register the ferry floors. This is not a qualified mount or loaded return.

## Fiftieth cycle: an orientation key does not locate the neighboring floors

[Registration preflight](registration-preflight/README.md) reproduced the
frozen results. A two-tab plan fits nominally and rejects the three exact
wrong quarter turns even with relaxed independent lateral play. The current
ferry definition still fixes separate chute/retainer boxes to the world;
the apparent motor base is visual only. There is no shared mechanical
interface in that model. The disengagement checks specify a requirement,
not simulated physical disconnects. Do not qualify a loaded handoff from
this sketch or transfer the bounds to a stock part.

## Fifty-first cycle: short source words are an unresolved boundary

The [341-row frozen sweep](tag-boundaries/README.md) replayed exactly:
252 nonterminal starts of length 2–4 reached the expected first ready
state and 84 explicit halt starts of length 2–4 reached an undefined
table instruction. All four encodable singleton starts, including the
halt letter, reached neither boundary in 5,000 table moves. Empty input
was rejected by the encoder. This refutes treating accepted singleton
inscriptions as having the same demonstrated terminal behavior; it does
not show nontermination. A restriction to productions of length at least
two prevents new short words, but universality and a faithful decoder under
that restriction are not established.

## Fifty-second cycle: singleton counterexamples leave the tape behind

For the [four singleton inputs](tag-terminal-encoding/README.md) of the
frozen source, exact replay observes q2 and a blank forward ray by table
moves 4, 40, 182 and 252, with no earlier positive ready state or halt.
The literal blank rule writes behind the next head and stays in q2;
the generic invariant checks in Lean, while Python certifies the four
entry prefixes. These inputs therefore do not halt on infinite tape.
A finite ideal array with enough room for entry instead reaches capacity
under the existing finite-prefix correspondence. This closes the
particular capped observation as a genuine mismatch, not the problem
of compiling a universal source or of demonstrating physical transport.

## Fifty-third cycle: shared material path for floor registration

[Common-rail replay](common-rail-preflight/README.md) passed exactly.
A custom material union connects both trimmed floors to the seat pillar;
removing one leg breaks the intended attachment graph. A deliberately
opened seam fails the geometric span limit. The additions clear the
modeled neighboring fixed and moving geometry, but the rotor housings
and walls do not inherit registration and the asymmetric key is not
integrated. No loaded test or stock kit claim.

## Fifty-fourth cycle: local blank does not determine source termination

[Guard obstruction replay](terminal-guard-obstruction/README.md) found
collisions between singleton-ray and valid in-flight q2 observations at
every sampled radius from zero to sixteen. The radius-16 pair shares
head address and window but the valid run still reaches a real halt.
The radius-5 pair instead has a correctly completed ordinary successor.
This excludes immediate decisions on those observations, not a deferred
guard, larger windows generally, or an explicit phase carried by wiring.

## Fifty-fifth cycle: a historical compiler route around short inputs

[Two historical parity fixtures](minsky-parity/README.md) reproduce under
the pinned 7×4 table with independently computed source transitions.
The same program reaches distinct parity exits after 6 and 7 tag steps;
all thirteen structural checkpoints match. An intermediate even word
has length three, rejecting a blanket lower bound of four. No assertion
about arbitrary input lengths, the mirrored instruction or halt follows.
Prior singleton counterexamples stand. Before adding a mechanical
detector, try proving a phase-specific reachable-domain invariant for
the inherited compiler.

## Fifty-sixth cycle: solid visual housing is rejected

[Housing replay](registered-housing/README.md) matched the frozen receipt.
Filling the current visual housing produces 45 strict rotor-child center
overlap witnesses out of 184 at phase zero, each persisting through the
modeled ±0.50 mm translation cube. Removing the solid is not an alternate
mount. A hollow housing needs a shaft datum and an explicit loaded keepout;
the visual envelope alone cannot supply either. No integrated or loaded run.

## Fifty-seventh cycle: arbitrary counters in the first tag pass

[Lean source proof](minsky-parity-induction/README.md) replayed exactly.
`MinskyParity.fullFirstPass` derives the first pass for arbitrary n,m,
using only the four actual productions and `SafeRun`. It uses exactly
n+m+2 deletions, with at least two symbols before each step.
`fullFirstPass_output` bounds the final length below by three. This is
source-level reachability, not a proof of parity selection, its
simulation by the pinned 7×4 table, or source halting.

## Fifty-eighth cycle: proposed rear shaft and bearing hit the retainer

[Independent static replay](ferry-datum-audit/README.md) found points
inside the proposed shaft and bearing and inside the modeled rear
retainer, with roughly 3.5 mm interior margin throughout the frozen
relative translation cube. The two controls remove those specific
witnesses, not all interference. A carried-ball radial estimate depends
on assumed pocket radius and does not cover feed or discharge. No loaded
run. Neither the modeled axis nor removal of the retainer supplies a
bearing attached to the rail.

## Fifty-ninth cycle: the first two historical tag passes compose

[Lean parity-separation proof](minsky-parity-second/README.md) derives the
arbitrary-size second pass and composes it with the first for each parity.
The two exact resulting words differ by a single leading marker. Lean
checks that every step has at least two symbols to delete and both outputs
have at least three. At zero, S itself removes the marker; on a positive
even counter the last s removes it. An independent literal replay for
n,m in 0–11 agrees with the full fixture's expected re-entry and step
count; that finite check is not a third-pass proof. No table or motion
claim follows.

## Sixtieth cycle: one entire historical source instruction is proved

[Lean selection and composition](minsky-parity-third/README.md) proves
all three source passes of the historical write-zero, move-right
instruction for arbitrary counters. Both parities, including zero
blocks, reach the expected next headers with the exact step count.
All sixteen source rules match the tested fixture. This does not
prove any other source instruction, simulation by the pinned table
on arbitrary inputs, halt compatibility, or a physical return.

## Sixty-first cycle: the literal interpreter reaches both nonzero-left exits

[Actual 7×4 table replay](nonzero-left-interpreter/README.md) preserved
the same rules and observed first structural checkpoints with n=1,
m=0/1. Both runs completed the new left-counter sweep; 23 positive
checkpoints match and both stop at source re-entry, not machine halt.
These are two finite traces, not lifting the Lean theorem to the table.

## Sixty-second cycle: the 18 mm retainer bore has no tolerance margin

[Static bore screen](retainer-bore/README.md) rejects a tested nominal
18 mm square bore: allowable face and bearing translations can put
them in contact. The two inequalities alone leave a strict nominal
window of 18–21 mm for positive bearing clearance and exclusion of
a nominal 22 mm sphere. No width in that interval has qualified.
Rotor slab separation in the model does not establish shaft or frame
attachment. The ball envelope still excludes the transition paths.

## Sixty-third cycle: a second instruction, not just new labels

[Historical write-one, move-right](next-instruction/README.md) changes
one of the sixteen source productions (A emits Cccc rather than Cc).
Lean covers arbitrary counters in both read parities. One extra pair
of left symbols and two extra tag steps distinguish it from write-zero.
A frozen 576-case sweep checks all three phase seams for both writes.
The instructions have not yet been linked in one source program or
proved to execute through the pinned interpreter for arbitrary inputs.

## Sixty-fourth cycle: two instructions in one fixed program

[Linked replay](linked-writes/README.md) observes 39 positive first
structural checkpoints across three pinned 7×4 table runs. In the
same program, right-count inputs zero and one select different
second writes. Changing the encoded continuation before execution
changes the second write on the same zero input. No rule table
changes within a run; the observer stops at second re-entry, not halt.
No general interpreter proof or physical claim.

## Sixty-fifth cycle: a continuous bearing flange hits the discharge floor

[Annular seat replay](datum-attachment/README.md) preserves the frozen
failure and a separate observer recording the margins. The flange
has positive-volume overlap with the real modeled discharge floor
throughout the translation cube. Removing its upper sector only
removes one witness. No valid material load path or dynamic handoff
is established.

## Sixty-sixth cycle: leftward motion requires an orientation boundary

[Right-first source representation](left-instruction/README.md) matches
an independent binary-tape oracle on 256 inputs and Lean proves
write-zero/left for both read parities at arbitrary size. The fixed
counterexample (left,right)=(1,0) shows that nominal right-first
decoding cannot be omitted. Alias-only exits do not swap the two
variable-length blocks, so a mixed-direction program is still open.

## Sixty-seventh cycle: a linked program reaches actual halt

[Linked terminal experiment](linked-halt/README.md) preserves two caps
at 60 million table steps under the original inscription. A second,
prospectively frozen inscription changes alphabet order, not the
source productions, inputs, acceptance gate or budget. The same
program stops at the undefined q3/0 transition on both inputs,
decoding distinct outputs in 20,117,359 and 29,637,774 table moves.
With only the initial cells allocated, the control reaches capacity,
not halt. Finite observer-verified table result; no marble execution
or general initialization, halt, or decoding proof.

## Sixty-eighth cycle: one proof kernel and a component-first reading path

The paper now begins with the one-bit part, follows A,A,B through the
two-latch assembly, and states where the storage agreement has been
restored. It ties that boundary to the cell and tape contracts, without
promoting a staged simulation to autonomous operation. The detailed
record below the opening is preserved.

[SourceMacro](clean-source-lean/README.md) unifies the separately
archived rightward-write proofs: one rule function parameterized by
the written bit, the same step and trace semantics, and one shared
separation/selection argument. Both parities retain exact step counts.
The literal source row comparison and 576 Lean regression cases pass.
All eight existing Lake packages build without cache through the
[clean audit](lean-audit/README.md). There is no mixed-direction or
mechanical proof in this refactor.

## Sixty-ninth cycle: the passive shortcut is too low

A [lossless energy bound](direct-return/README.md) uses the actual
inclined reader collider rather than the staged launch height and
includes the archived ball's translation and spin. The blind exit
is 124.52 mm short of a supported crossing; after the first ferry
the worst-case-for-rejection deficit is still 101.45 mm. Adding a
passive guide alone therefore cannot work at either recorded exit
under the model. This does not rule out a powered or redesigned
return. No loaded return trial was claimed.

## Seventieth cycle: appending the lift still changes upstream timing

The [startup ordering control](same-ball-prefix/README.md) retained the
existing assembly list as a literal prefix. Both active and isolated
extensions nevertheless diverged at tick 4542 and reached the second
crest three ticks early, failing the same one-tick gate. This rejects
append-only assembly order as a remedy, not every form of modular
registration. No particular solver mechanism or physical cause was
identified.

## Seventy-first cycle: a tall tray lifts the ball but does not return it

[Isolated contact replay](tall-lift/README.md) stages the 22 mm ball
at the blind mouth with the archived linear velocity and zero spin,
at a favorable phase. A prescribed open-loop tray captures and raises
it 205 mm, then releases it. The fixed tray control captures without
release. The released ball is outside the reader position and
velocity conditions. The prescribed trajectory does not establish
a manufacturable drive, a registered component or an autonomous return.

## Seventy-second cycle: the reader port is not a starting pose

[Reader dock audit](lift-dock-envelope/README.md) records the actual
60 mm lattice port in the chosen world datum, (90,60,0) mm, outward
normal −z, versus the (90,73,5) mm staged ball center. A hypothetical
200 mm center lift leaves 21.217 mm above the staged center, but a
free drop would arrive with a vertical component not present in the
360 staged trials. Neither tested samples nor empty wall clearance
define a continuous capture envelope.

## Seventy-third cycle: make timed occupancy explicit

The existing semantic engine holds a marble in its component until
that passage's exit event, using its declared duration and any
stateful wait. Its in-flight coordinate is the entry anchor; it does
not track internal cells of a multi-cell component. The physical
backend samples the body center. The paper now separates these two
observations, and the next connector gate requires an explicit
timed route for internal-cell claims. Focused existing tracker,
lattice-machine, and lattice tests passed 19/19.

- Tall-tray [center-cell replay](tall-lift-cell-audit/README.md): the
  powered 960 Hz run changed signed 60 mm center cells eight times;
  disabled capture changed once. The mechanical receipts are unchanged.
  Same simulated body within each isolated run; no installed return or
  measured continuous-time position claim.

- [Two-bit open register](counter-physical-frontier/README.md): 8/8
  nominal Rapier runs and 4/4 carry-removal controls. Verified low/high
  branch, hinge state and 250 ms hold. The ball did not return; this
  does not change the public counter's route-only label.
