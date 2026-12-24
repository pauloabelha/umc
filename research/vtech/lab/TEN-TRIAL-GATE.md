# Ten-run physical qualification gate (24 December)

A ten-run gate uses distinct, frozen launch offsets rather than ten
deterministic copies of the same trajectory. No successful nominal replay
is silently upgraded to stock qualification. Report separate contracts:

* stock-inspired connected ramps: both materials, ten lateral offsets
  each, crossing and 0.30 s settled capture; 20/20 pass. Remove ramp B:
  20/20 correctly fail capture.
* M-56 magnetic zipline, existing distributed-field boundary injection:
  ordinary/field6 10/10 correct near T17 modeled outlet apertures,
  metal/field0 10/10 near negative control, metal/field6 **0/10** far
  T06 outlet apertures despite 10/10 far-region flags. Every field6 metal
  failure is retained. No unmodified stock qualification.
* M-18 hinged scoop, both mixed input orders at ten offsets: **0/20**
  full batch exit through actual modeled receiver inlet plus automatic
  empty reset. Region events alone are not exit evidence.

The next M56 source-oriented variant uses 5716 p21 B02 (orange) at F7,
B05 (red) at I7, and green T04 curved exit; the p3 side diagram shows
receiver bed below support top. The hidden B05 internal passive scoop
is explicitly an unmeasured candidate, not manufacturer CAD. Its
fixed guide hypothesis passed ordinary/field6 and metal/field0 near
controls (10/10 each) but **0/10 metal/field6 far T04 port**. The nominal
near-center metal trial reaches x≈0.67 then loses forward momentum before
the end; full samples preserved. This local failure motivates a new
clearance profile, not changing acceptance or claiming successful sort.

Reproduce unchanged fixtures:
    node research/vtech/lab/ten-trial-stock.mjs
    node research/vtech/lab/m56-handoff-screen.mjs

The separate prototype ladder uses ±0.0018 m (ten distinct shifts) in
the inlet lateral direction, only as launch fixture variation; no
geometry, actuator, expected result or deadline changes. It is not a
stock evidence substitute. Its full qualification run is recorded
separately after completion. No claim of literal perfect fit without
measured manufactured pieces.

The 30-case custom prototype ladder finished **300/300** collision
simulations with ten distinct lateral launch offsets per input/state,
including both retained-bit starts and the preset Boolean routing gates,
half adder, two-bit carry and four-bit INC. Raw events retained in
ten-trial-prototype.jsonl.gz; exact summary in ten-trial-prototype-summary.json.
Preset routing remains preset, not a writable shared-memory gate. No
generalization to physical stock. The closed two-bit counter forty-run matrix is now complete as a
separate qualification: **40/40** collision simulations, four initial
words × ten frozen launch offsets. Each run completes eight increments
with eight 250 ms retained-state holds and seven observed returns of
the same marble, after one launch. Totals: 320 increments, 280 returns,
320 holds. Simulated duration 177.395–180.301 s per run. The unchanged
custom four-lift fixture is not stock VTech. No extrapolation to
untested tolerances or circuitry. Full events:
`ten-trial-counter.jsonl.gz`; summary: `ten-trial-counter-summary.json`.
Reproduce: `node research/vtech/lab/ten-trial-prototype.mjs --counter`.

A second explicitly provisional M56 guide clearance variant was tested
after diagnosing the first guide's premature stop at x≈0.67. It delays the
scoop entrance and lowers it underneath the magnetic strip before rising
to the same source-oriented B05/T04 bed. Ordinary and field-zero controls
again 10/10 correct near exits, field6 metal **0/10** far T04 exits.
Samples and exact guide variant retained separately. The actual B05
internal guide remains unobserved; further blind tuning is not a stock
realization. The next meaningful mechanical evidence is the guide's
real swept cross section, magnetic force/gap, and pickup/discharge video.

The browser now offers the failed B02/B05/T04 clearance hypothesis as a
labeled selectable source-layout experiment, with manufacturer-family
orange/red/lime colors. The physical top view intersects the actual
modeled oriented collider boxes against reference cells (including
moving bodies), excluding decorative supports. An amber marker follows
the real sampled centre; outlined cells identify multiple intersecting
leaf colliders. This is not declared stock lattice ownership or a
physical clearance certificate. Browser 390/1440 tests pass. The pane
links to this physical lab explicitly as separate component fixtures.
