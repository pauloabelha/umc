# M-56: first free-fall envelope before an ordinary-marble receiver

27 December 2026. The [manufacturer's construction element overview, US
571600 construction plans PDF p.3 (printed p.2)](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3)
explicitly shows the two types taking different paths: the metal-core
marble hangs below the sloped yellow M-56 bar, then reaches the far blue
block and gray track; the ordinary marble follows a dashed falling arrow
from the near end into the space below the bar. The drawing **does not
show a receiver for that ordinary fall**. It does not certify a left
outlet, an internal vertical passage in a B-01 stack, or an auxiliary
T-17 curve. The missing receiver is a mechanical interface, not a
magnetic-force parameter. The two different heights in this side view
are illustrative, not a calibrated cross-section.

In full level 3 the [steps 3-2–3-4, pp.15–16](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=15)
place B-02 and B-01 beneath the near span. Their contact roles, internal
surfaces and connectivity are not established by the drawing. Level
2's different assembly (p.12, steps 2-5/2-6) uses B-05 and B-03 to
mount M-56 with T-17, T-04 and stacked supports below; these are not
interchangeable with the level 3 B-01 posts. Level 3 subsequent
steps 3-5 through 3-11 were examined; they do not expose the
already hidden sub-bar contact surfaces. No stock route is added.

## Small experiment: solve the receiver's necessary inlet footprint

Use the prior frozen Rapier center and ordinary-marble approach settings.
Delete only the inferred T-17 catch **before** launching, then observe
the first descending crossings of four horizontal center planes.
The rest of the world remains but must produce no contact impulse
before these crossings. No fixup, added receiver or force has been
inserted. This is a deletion-control and free-fall transport diagnostic,
not an attempted complete sort. The earlier model places the ball once
at an assumed near-strip release configuration; that is still not an
observed common upstream entrance.

Fixed sweep: 3 solver rates (480/960/1920 Hz), 3 speeds (0.25/0.35/0.45 m/s),
3 offsets (-0.08/0/0.08 model cells), 3 initial approach gaps
(0.05/0.10/0.20 cells). Each of 81 independently prepared launches
must cross all four fixed model heights (2.50, 2.25, 2.00, 1.75 cells)
with no positive contact impulse; compare the x-direction crossing
to analytic ballistic transport. All 324 observations passed that
limited test. This is **not 81 successful sorter trials**.

For downward initial velocity u >= 0 and center height h below
release, the time is t=(sqrt(u²+2gh)-u)/g, x=x0+vx*t.
Observed discrepancies are at most 0.002407, 0.001186 and 0.000591
model cells as timestep is halved. This checks free-fall numerical
behavior across the sampled inputs, not contact convergence or
physical calibration. See checks.txt for the exact sampled projected
envelopes. The final plane spans nearly 0.416 model cells along x for
the centers alone; the projected full spheres need about 0.962 cells
of width to enclose that particular set. Height choice, catcher
position and speed envelope interact. The span is a necessary
condition for a full-sphere aperture at that plane, not sufficient
for a receiver or a universal bound over continuous inputs.

A lower receiver attached to the actual B-02/B-01 must be measured;
map its opening to these physical quantities, replace assumed launch
states with measured ones and check containment, then contact dynamics
and readiness. Do not rotate or widen an inferred T-17 to claim stock
fit. The near outlet may need an ordinary drop followed by real stock
transport. The source drawing gives intended discrimination but not
a closed, repeatable two-output contract.

## Reproduce

Frozen inputs are in main commit ddd8cb68195b850ca7cec14582a9f17c5da62732,
research/vtech/lab/m56/evidence.zip. Extract them into a temporary
directory with the Node dependencies (@dimforge/rapier3d-compat 0.20.0)
and copy measure.mjs into its factory-drop/ subdirectory. Verify the
four dependency hashes in dependencies.sha256 from the extracted root.
Then run:

```sh
node factory-drop/measure.mjs > fresh.jsonl
gzip -dc factory-drop/freefall.jsonl.gz | cmp - fresh.jsonl
python3 factory-drop/check.py | diff - factory-drop/checks.txt
```

The raw JSONL is archived losslessly; two consecutive runs matched
byte-for-byte. No production, Lean, stock geometry or Gate 1A changes.
