# Mechanics contracts: first research step, not a stock qualification

## Evidence and scope frozen on 26 Dec 2026

The question is whether we can isolate reusable proof obligations before
solving real contact dynamics, with nonempty admitted inputs, explicit
inlet, logical state and outlet, exit versus readiness, faults, nontermination,
and genuine envelope inclusion. This is standard contract reasoning, not a
novel theorem about physical dynamics or a claimed complete HIOA library.

PortContract.lean contains a typed conditional serial composition lemma.
The independent model relation must include all maximal physical-model
behaviors (including faults, jamming and divergence). The record requires
nonvacuity and at least one outcome for every admitted input; its correctness
premise requires all outcomes to be successful with bounded readiness.
The record explicitly computes the required logical output from retained state
and inlet, NOT complete microscopic input. The serial lemma assumes an
isolated serial interaction and a valid transport function; it proves
input/output inclusion is enough for abstract composition, not that an
arbitrary function or physical mate is valid or that an actual track waits
for readiness. Readiness is distinct from first exit; a concrete checked
counterexample has identical first exits and different readiness states.
Times in this first record use declared integer units; a continuous model
needs its own certified bounds or a sound map to those units. No general
concurrent feedback or Lean mechanization of ODE/contact solutions is claimed.
The serial reuse extension below models repeatedly visiting a ready component.

RailEnvelope.lean is a separate exact numerical algebra example.
Source-derived straight-track length: 300 mm from the proposed model in
src/components/straight-track.js (approximate dimensions, NOT VTech
measurement). Existing simulator stand-alone launch is 0.4 m/s and starts
halfway along the rail; this proof intentionally models a FULL rail from its
inlet at x=0. Proposed ideal speed envelope 400..500 mm/s is NOT a tested
physical range. It assumes zero net longitudinal loss, no side contact,
centered motion and retained rolling contact. Analytically x(t)=v*t,
v constant. From 0<v, the real-valued path exists uniquely in this ideal
ODE, is strictly increasing, first exits at tau=300/v, and 0.6<=tau<=0.75 s.
For a solid sphere of radius r rolling without slip, initial spin v/r
is retained under this particular ideal model. The rail is always ready
for the next isolated marble once cleared (additional clearance/arrival
guard and multi-ball behavior still need to be justified). The Lean code
proves rational arithmetic relations for any rational input in the interval:
existence of nonzero numerator and denominator, cross-multiplied exact
time bounds, exact exit-position equality, before-exit comparison,
nonempty speeds, and velocity-only inclusion in a hypothetical receiver's
300..700 mm/s interval. A receiver requiring >=450 mm/s has a checked
400 mm/s counterexample. It does NOT establish real-valued dynamics,
rolling contact, spin, clearance, actual source simulator agreement,
contact impulses, or full port compatibility. No physical experiment.

## Reproduce
Lean 4.24.0, Std only, warnings as errors:
  lean -DwarningAsError=true PortContract.lean
  lean -DwarningAsError=true RailEnvelope.lean

The first two modules contain 25 named theorems. The full current work
is indexed below; those definitions and arithmetic proofs do not close L0. First exit and readiness counterexample is a logical distinction,
not an observation of the existing rocker. Next: derive a source-specific
model with friction and actual entry/exit observations, audit the rocker
readiness interval from uninterrupted model traces, and prove/validate a
nonzero robust domain. No higher gate unlocked.

References: Lynch et al., Hybrid I/O Automata (2003);
Benveniste et al., Contracts for System Design (2018);
Immler, Verified Reachability Analysis of Continuous Systems (2015).
See the master mechanical-bridge plan for primary source links.

## Source-derived rocker bridge: evidence progression

The subsequent folders supply reproducible checkpoints of the same proposed
rocker fixture, not separate production implementations. Each has a local
manifest. Read them in dependency order:

| Step | Artifact | What is checked | What remains |
|---|---|---|---|
| 1 | [rocker-readiness](rocker-readiness/README.md) | 100 observed exits and delayed clearance; no mechanism reset | robust output/settling domain |
| 2 | [dual-release](dual-release/README.md) | 36 admitted two-ball runs; 30 overlapping insertions rejected | actual release and transport contract |
| 3 | [contact-regions](contact-regions/README.md) | observed rocker contact windows; conditional discrete separation lemma | independent continuous contact envelope |
| 4 | [inlet-capture](inlet-capture/README.md) | ideal free flight, first-face impact, exact arithmetic bounds | calibrated geometry and contact law |
| 5 | [inlet-rolling](inlet-rolling/README.md) | ideal friction-cone and rolling envelope; 42 pointwise comparisons | contact at the lip and beyond |
| 6 | [ramp-lip](ramp-lip/README.md) | exact nominal lip envelope; 42 observations; immediate-flight shortcut rejected | isolated and coupled edge contact |
| 7 | [edge-regime](edge-regime/README.md) | ideal rolling necessarily loses static feasibility while positive reaction remains; separate positive impulse and solver-contact tails in same 42 receipts | sliding, competing contacts, impact, readiness and real hardware |

| 8 | [edge-separation](edge-separation/README.md) | ideal positive-slip continuation; unique loss of normal reaction and exact departure enclosure; 14 axiom-free arithmetic lemmas | flight, rocker impact, model calibration |

| 9 | [ballistic-transfer](ballistic-transfer/README.md) | ideal first rocker contact with no inlet recontact or fixed-body collision; exact 790-cell clearance check | contact surface, impact, logical exit and actual model validation |

| 10 | [first-divider-impact](first-divider-impact/README.md) | ideal first strike is divider; incident impulse loads current stop, not opposite pose | coupled stop response, later board strike and actual exit |

| 11 | [rocker-impulse](rocker-impulse/README.md) | 42 fresh solver observations confirm first positive divider impulse, but 28 initial angular velocities oppose its incident moment | coupled stop constraint and independent physical validation |

| 12 | [timestep-sensitivity](timestep-sensitivity/README.md) | 30 fresh runs plus 10 archived: identical correct outlets and first divider, but every release changes initial angular sign across resolutions | transient model convergence, robust readiness and stock validation |

| 13 | [rocker-event-order](rocker-event-order/README.md) | all 72 raw traces end in one of three exit-prefix words; five Lean monitor theorems, 996 rejected synthetic corruptions | authentic readiness events, physical measurement, robust model coverage |

| 14 | [lift-phase](lift-phase/README.md) | 16 unmodified ferry model runs; phase-zero escape vs exit at different resolutions, plus conditional energy ledger | actual lift dynamics, calibrated capture, motor work and connected handoffs |

No step licenses skipping its remaining obligations. In particular the
last two checkpoints show why first solver contact or a geometric boundary
does not automatically identify a mechanical switching event.

## Complete local proof index (26 December)

[proof-index.json](proof-index.json) is a machine-readable index of every
named theorem in the 18 standalone Lean modules, with source SHA-256,
exact declaration name, printed dependencies, checked scope and remaining
physical obligation. The full local audit contains **155 named theorems**
and only the standard Lean axioms Classical.choice, Quot.sound and propext.
This count is not the number of all generated Lean declarations or a
claim that the files have already been integrated into the main lake build.

Recheck the frozen index and each archived audit with one command:

```sh
python3 verify_proofs.py --lean lean
```

The script rejects a missing/unindexed Lean module, unaudited named
theorem, unexpected import, source/audit mismatch, nonstandard axiom,
wrong Lean toolchain version or stale index. It executes the actual
sources using Lean 4.24.0 with warnings treated as errors. No outputs
are overwritten during ordinary verification. A deliberately changed
proof must be audited and the index regenerated explicitly.

The new index is a reproducibility gate, not a proof of continuous
dynamics, contact-solver completeness, physical geometry, readiness or
stock VTech qualification. No higher stack gate is unlocked.

## Serial feedback and nondeterministic handoff (26 December, 05:20)

A first exit is only the start of the next obligation. A returning ball may
enter too soon, carry the wrong state or energy, or never return. An
existentially good transport trajectory does not rule out another bad one.

The extension in PortContract.lean makes a handoff an explicit potentially
failing or diverging operation. For each completed visit, its actual model
relation must have an outcome and **every** outcome must be a successful
arrival. The next input must be admitted; its retained bit must equal the
preceding visit's result, and its inlet must match the fixed routing.
Concrete predicates `carry` and `mate` explicitly require persistence
through idling and transport from the actual exit. Arrival time is measured
from the start of the previous visit: it must be no earlier than readiness
and no later than readiness plus the declared travel bound.

- `handoff_correct` and `handoff_no_fault`: correct admission, state,
  inlet, concrete carry and mate, time, and exclusion of modeled failures.
- `reuse_exists`, `reuse_extend`, `reuse_append`: each admitted finite
  prefix can continue any finite number of visits; this does not choose a
  fresh initial state. Only the actual handoff yields the next input.
- `reuse_sound`: every such finite history matches the ideal recurrence
  and takes at most n × (component deadline + transport bound) ticks.
- `ideal_unique` and `reuse_deterministic`: equal length histories from
  the same abstract start give the same logical bit/outlet trace and last
  abstract state, irrespective of choice of admitted handoff.
- `existential_handoff_insufficient`: one compatible possibility alone
  permits an incompatible one.

A small exact toggle fixture checks the composition without pretending to
be stock hardware. Idle/return elapsed time may be either two or three
ticks per visit; all successful arrivals enter the same inlet.

| Start pose | First result/outlet | Second result/outlet | Total ticks |
|---|---|---|---|
| 0 | 1 | 0 | 4 (two fast returns) |
| 0 | 1 | 0 | 6 (two slow returns) |

`two_reuses_different_timing` checks both runs.
`early_return_rejected` rejects re-entry at tick 1 (first exit, but
not ready), and `stale_bit_rejected` rejects a cleared bit instead of the
retained pose. The test fixture's timing is synthetic, not measured.

**Scope:** conditional and serial. The actual mechanical model must still
establish all its maximal visit and handoff outcomes, full pose/velocity/spin
transport, persistent state ownership, finite delay, physical drive
and energy, absence of interference, and admissible initial conditions.
The theorem does not justify reinitializing a simulator between visits,
nor does it prove arbitrary parallel feedback, a stock connected
assembly, or indefinitely supplied energy. It gives a reusable finite-run
obligation once those concrete hypotheses have been established.

## Powered lift: finer-resolution failure and a candidate pocket clock

See [lift-convergence/README.md](lift-convergence/README.md). The original
phase sweep plus 20 fresh finer-resolution observations include two
escapes, one at 1920 Hz. Exit delay remains sensitive at 7680 Hz.
All 34 successful exits occurred within a post-hoc 22.396 ms window
modulo the source wheel's one-second pocket period. This suggests
separating phase-specific discharge from bounded capture progress,
but it does not establish either contract. No new physical qualification.

## Lift capture in a rotating coordinate frame

See [lift-capture/README.md](lift-capture/README.md). Four selected
contrasting runs match frozen uninstrumented output exactly; 78,206
per-tick records reveal repeated pocket contacts before the failed
capture/escape, and near-identical successful post-30-mm transport.
Rotating each observed pocket to a reference frame yields very similar
positions across three successes. This motivates a physically meaningful
candidate capture envelope but does not certify one.

## Retention by an isolated-hinge energy barrier

See [rocker-retention/README.md](rocker-retention/README.md), a new
conditional certificate independent of the disputed impact order. It
excludes an upright crossing when the remaining kinetic energy and
bounded future positive work are strictly below the gravitational
barrier. The exact nominal source arithmetic leaves approximately
0.493 µJ of margin at 0.35 rad and 6 rad/s before further work;
a conservative integer limit is 492 nJ. Isolation, the actual energy
law and inlet readiness remain open. Ten new theorems bring the
standalone index to 121 names in 13 modules, not a full lake integration.

## Full sphere separation from the swept rocker

See [rocker-isolation/README.md](rocker-isolation/README.md). A conservative
source-derived rigid swept slab establishes at least a 33 mm horizontal
gap between the full nominal marble and the rocker at the outlet
planes. All 2,100 recorded samples across 100 previous runs satisfy the
separation and retention-entry predicates, but no future outward
trajectory or whole-component readiness is established. Seven new Lean
theorems, 155 names across 18 standalone modules.

### Complete projected fixture separation (conditional)

[outlet-flight](outlet-flight/README.md) distinguishes the outlet crossing, rocker separation, entire fixture separation, and receiver admission. The 100 archived nominal runs satisfy the stricter sampled clearance by 50 ms, but end in uncontained flight. Eight standalone Lean theorems check the stated arithmetic and conditional outward displacement, not the complete real dynamics or a successful handoff.

### The joint and the proof cut (nominal connected seam)

[receiver-seam](receiver-seam/README.md): all 20 modeled traversals passed with two actual aligned receiver tracks. Every receiver contact begins before the bare fixture guard; an earlier geometric corridor separates the moving rocker from the receiver, not the fixed outlet floor. Nine Lean separation/guard lemmas and independent frozen trace replay; continuous proof and stock qualification remain open.

The receiver seam also has five conditional ideal rolling/no-return lemmas. All 15,649 sampled post-guard states were floor-only and remained inside their initial outward translation/rolling speed hull, with small per-step numerical deviations. This does not close the seam between earlier rocker clearance and later entire-fixture clearance.

Five conditional momentum-budget lemmas now specify the missing seam inequality. The 2,441 nominal seam update pairs expose 582 incompletely accounted per-step impulses even though their recorded cumulative budget is small. The validated residual bound remains open.

## Generalizing the barrel threshold without assuming a stock count

[barrel-threshold](barrel-threshold/README.md) addresses the two-meeting
protocol when a candidate barrel requires k participants. A padded
rendezvous admits a control, one writer and k−2 distinct padding roles.
Thirteen new Lean theorems: the full-load and three maximal proper-load
inequalities are necessary and sufficient for a robust quasistatic
additive threshold over rectangular intervals; finite traces refine the
binary rendezvous when padding arrivals are hidden. An independently
exhausted 544,000 synthetic interval cases found no disagreement.
Distinct admission, full discharge/return, progress, dynamic tipping
and stock qualification remain open. The independent conditional library
now has 168 named theorems in 19 standalone modules.

### Occupancy-dependent torque at a candidate tipping trough

[seat-torque](barrel-threshold/seat-torque/README.md) shows why a count
or total mass alone is not enough: at a fixed pose, each role contributes
mass times its horizontal moment arm. For two distinct, unrestricted
seats, nine new Lean theorems establish the exact rectangular interval
screen and a negative control with one stable and one tipping full
arrangement at the same count. An independently tested general sorted
assignment shortcut uses the pair exchange identity; full general
rearrangement is not mechanized. The official M-18 build illustration
does not certify stable seats or dimensions. The separate conditional
index now contains 187 named theorems in 21 modules. Real measurement,
impact, discharge, admission and rearm remain open.

[Rolling-momentum ledger](receiver-seam/rolling-budget/README.md): exact bottom impulse cancellation and off-axis residual bound; held-out nominal envelope failures retained, physical contract open.

[Interval timestamps](event-time/README.md): seven conditional Lean
theorems distinguish certified, possible and impossible event ordering.
Earliest feasible timestamps give a complete linear-time check for a
prescribed chain; pairwise feasibility can fail globally. Frozen
diagnostic replay preserves ambiguity in six same-tick encounter
histories and never invents readiness, the next arrival or stock trials.
