# VTech visual physics laboratory

Launch the integrated VTech branch route `/research/vtech/lab/` after `npm run build` (Vite root multi-entry build), or after installing the pinned repository dependencies, standalone: `npx vite --host 127.0.0.1 --port 5182` from this directory, then `npx vite build`.

- `catalog.mjs` gives **provisional** cell-native component dimensions, source page, named ports and coloring; `_size` values are schematic occupancy estimates, not measured stock dimensions. Tapered channels are created from the same segment boxes used as collision shapes. Rendering has no authority over physics.
- `physics.mjs`: shared Rapier geometry and live bodies for M56 strip/T17/T06 proxy and M18 hinge/T14/T08/M07 proxy. Gravity and rigid-body impulses, joint limits and explicit static magnetic force. Drop controls are external experimental feeds. Observers record position crossings and escapes only. Support housings, base styling and magnet end clips are visual reference approximations, not collision guides; source gaps and unmeasured internals are explicitly visible in the evidence panel. Positions use cell units, with provisional SI mapping only for solver. No exact VTech molded dimensions claimed.
- `app.mjs`: WebGL with physically based plastic material/clearcoat/procedural grain; CPU projection fallback of the same shape/body scene graph if WebGL is unavailable. Desktop/mobile, orbit, zoom, two separate material inputs, mixed sequence, pause/resume, reset, field strength including zero, collision geometry overlay and live event trace. Source links from the official manuals. No public claim of fully functional stock sorter or barrel. The component cards declare geometry/ports provisional.

## Run and evidence

```sh
node test-physics.mjs
node barrel-screen.mjs
node barrel-clearance-screen.mjs
# With a working Chromium binary and preview server at :5182:
CHROME_BIN=/path/to/chromium node test-ui.mjs
```

Tests run against pinned Rapier 0.20 and Three 0.185. Desktop 1440×1050 and mobile 390×844 actual browser UI verified (CPU fallback because local Chromium cannot create WebGL). Drop both material types, first metal crossing qualified **strip envelope only**, pause/resume, tab switch and M18 feed, no page JS errors. No GPU visual verification in this environment; the three-dimensional GPU version is code-built but not claimed tested. Standalone and root multipage Vite build succeeded. Full exact source of recent UI and physics tests accompanies receipts. `ui-results.txt` records browser exercise; simulation timestamps depend on browser wall time.

Actual M56 test: with field=6 the metal crosses the far-envelope test; plastic drops earlier; disabling the force makes metal fail that envelope; a mixed pair behaves accordingly. Both then escape the unqualified test fixture, so **no successful stock capture**. Near/far visible mounting clips are approximate; projected socket gaps ~0.12/0.13 cells, not claimed snapped/qualified. T17 falls and far B05 internal guide remain the most important actual hardware gaps. This is a useful interactive model for falsifying a geometry proposal, not a simulation of a verified stock sorter. The UI explicitly reports escape events.

M18 feed reaches a hinged moving bowl. 32 mixed-load tests with four balance values and four stops; additional 48 clearance-variation tests with two stops, three lower ramps, four balances and two orders. None achieved two outlet-region events after both injections and empty reset. Lowering the unqualified T08 receiving ramp allows larger rotation than baseline but still fails full contract. For ramp offsets below the nominal base this is only a clearance diagnostic, not a plausible stock geometry or an attempted assembly. All negative receipts preserved. An outlet-region event is not an actual catch. Restoring mass and hinge travel are not measured. Next obtain actual empty balance, pivot/stop and rounded bowl profiles and fit the real T08 coupling. No manual action or software resets during a trial.

### Transport and circuit ladder (Dec 24)

The lab now starts with a complete stock-inspired gravity transport experiment,
with an actual physical receiver and two connected ramps. The inferred dimensions
are **not manufacturer measurements**. Success requires crossing the exit plane
then remaining in the receiver below the speed threshold for 0.30 s. Removing
ramp B gives the negative control. Six material/offset combinations for each
configuration give six successful captures and six correct failures.

The separate `circuits.html` ladder reuses the existing UMC contact simulator,
wiring and geometry instead of substituting semantic movement. Thirty replay
cases cover two rails, three powered laps, two initial rocker states, three
toggle laps for each initial bit, the complete truth tables of NOT/AND/OR/NAND/
XOR/half-adder, open two-bit carry and open four-bit INC. Preset input switches
are static paths, **not** shared writable logic; the older general logic
demonstration remains withdrawn as a universality witness. The closed two-bit
counter, DECJZ, and physical universal construction are marked open. No
conclusions about stock fit, material selection, or M18 shared memory follow
from the prototype replay.

From repository root: `node research/vtech/lab/test-track.mjs`;
`node research/vtech/lab/test-curriculum.mjs`. JSON summary and gzip-compressed
complete traces are reproducible outputs. `test-circuit-ui.mjs` drives the
actual preview: positive capture, remove-track failure, three-lap loop, and
two-bit carry, with mobile and desktop viewports. Set CHROMIUM_EXECUTABLE if
using a system Chromium and LAB_URL if the server differs.

### Bounded closed two-bit counter

The circuit ladder now also exposes the independently archived
[counter-eight fixture](../../shared-toggle/counter-eight/README.md).
`counter-fixture.mjs` extracts the exact construction of the pinned tapered
return replay (source SHA-256 embedded in the file); no collider, elevator,
position, or launch is altered. `counter-run.mjs` runs it with the existing
Rapier backend and observes actual exit apertures, rocker angles, collector
words, incoming reader crossings and 250 ms holds. The browser rerun began at
00 and completed all eight increments; removing the return floor produced a
fall after one increment. Four powered lifts and the large collector are
custom prototype geometry, not a certified retail VTech assembly.
The historical receipt covers four starts × two rates. The new replay
receipts are kept separately, with a full test command:
`node research/vtech/lab/test-counter.mjs`.
All four new intact runs passed eight increments at 960 Hz (32 total);
all four matched return-floor cuts fell after one increment. Full new
compressed receipt and summary are pinned below. Browser reproduced
the intact 00 and cut 00 cases, with no page errors.

### Dual execution inspector

The **Physical · Rapier** and **Semantic · local rules** controls build the same
circuit fixture and reset its initial state; no live physical session is
reinterpreted as a semantic one. The semantic backend uses the existing
`SemanticExecution` / indexed `Circuit.pass` and `Circuit.next` rules.
Geometry is for rendering only. The custom counter uses the same closed
fixture's connections and checks eight collector crossings. Removing the
physical floor remains a physical-only fault experiment.

The overlay is read-only: orange denotes sampled motion, teal denotes discrete
semantic port checkpoints. The cell readout uses actual declared lattice cells
when provided by the semantic tracker; otherwise it is explicitly a reference
cell containing the displayed port. No claim of a certified route through
intermediate cells is made for non-lattice assemblies. Physical cells are
sampled marble-centre cells, not a collision or clearance certificate.
The active component is tinted; the historical custom physical counter reports
its last observed port rather than inferring unseen component transitions.
Step advances one backend step, and Follow marble moves only the camera.

Reproduce: `node research/vtech/lab/test-semantic-ladder.mjs` (52 cases);
`npm run build`; serve the build on port 4294 and run
`CHROMIUM_EXECUTABLE=/path/to/chromium node research/vtech/lab/test-highlight-ui.mjs`.
Both 390px and 1440px viewport checks passed. Stock qualification remains open.

### Tic-tac-toe: an interactive input/output experiment

`tic-tac-toe.html` is a separate ideal switch-network experiment, **not** a
qualified physical assembly or a Lean universal-interpreter program. It
compiles a finite interactive two-player game into 558 S/L sites and 1,674
static destinations. S branches on the old bit and flips it; L flips and exits
independently. The paired switches and duplicated blind entrances follow the
construction in `research/shared-toggle/q2-compiler/q2.py` (Ani et al.).
Each logical X/O/turn bit has separate synchronized read replicas. A read
restores its selected copy along a fixed branch-specific return; a write
traverses all replicas. The input station supplies only the chosen inlet and
releases one abstract control marble. No board evaluation occurs in the
runtime's `step()`: it flips a retained bit and indexes one fixed wire.
The UI decodes the board only after a terminal/wait boundary.

`node research/vtech/lab/test-tic-tac-toe.mjs` explores all 4,520 reachable
nonterminal boards and each of nine entrance choices (40,680 transitions,
including 24,513 invalid requests and 2,862 terminal moves). It compares each
result with an independent game oracle, checks every replica and auxiliary
return flag is canonical, and rejects a cut control. Maximum 506 primitive
crossings per move. The two browser sizes were tested with a deliberate
occupied-square request, an X win, a halt, and reset. This does not establish
a stock mechanical waiting latch or prove the game in Lean.

The mobile and desktop input control now combines selection and release into a
single square tap. Regression test also confirms the nine entrances are locked
during a traversal; the ideal network is unchanged.
