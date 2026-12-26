# Rocker qualification: a small real build before larger circuits

**Status:** bench design, no hardware measurements, no purchase or contact.
The proposed source T-gate fixture is not a validated stock VTech part.
Do not call it one. The purpose of this protocol is to establish a
nonempty reusable input region and expose real failures, not to make a
simulation pass by choosing a favorable timestep.

## A. Identify the mechanism

One unit of the actual part, both outlet receivers, a fixed support and a
reproducible launch rail. Record manufacturer part number, photographs of
the inlet, hinge, stops, exits and connections, batch/condition, and exact
assembly inventory. If this is a custom rocker, name its differences and
materials. Record fit and stable support before launching anything.
Measure nominal and observed ranges of ball diameter and mass, pivot-to-
board/stop geometry, passage clearance and friction/contact surfaces.
Use a ruler/caliper and a calibrated view, with recorded instrument
resolution. The source fixture uses an 11 mm radius nominal ball; neither
that radius nor dimensional ranges is yet established for stock toys.

## B. Observe without controlling

Use a fixed camera with a timebase and a scale in the motion plane; if
occlusion prevents tracking spin or exit alignment, add a second
synchronized view and a marked test ball. A marking must not change
rolling behavior enough to alter qualification; compare unmarked trials.
Frame rate and uncertainty must be recorded. For an illustrative 240 fps
camera the frame interval is 4.17 ms: it cannot resolve a 1 ms order
difference. Represent each event time by an interval, never infer exact
simultaneity from one frame. Impulse magnitude cannot be inferred from
a video contact label alone. Do not require perfect recovery of hidden
forces: evaluate the observable pose, actual exit and readiness directly.

Collect position/velocity/spin at inlet and outlet, pose and angular
velocity, outlet identity, and the actual clearance region. Measure
settling and verify that a subsequent marble can enter without interference.
Observe unaltered return to ready, not an expert resetting the state.
External bench release is explicitly external energy; no autonomous loop
or hidden drive is implied.

## C. Freeze domains and tests before holdout

Separate a pilot for identifying parameter and measurement uncertainty
from a holdout block. Pilot: both poses, centered launch, then varied
offsets, input speeds and spins selected within geometrically possible
inlet bounds. Include perturbations of part alignment, different balls,
and repeat assemblies. Use the source model's nominal geometry only as
a starting point. Freeze the intended envelope and fault/timeout policy
before measuring holdout. Keep any launch outside admissible input
separately marked and record every attempted release. If the envelope
shrinks, create a new version and new holdout; never delete an old failure.

For every accepted trial, require one intended outlet, opposite stable
pose, no jam/escape/collision or unauthorized intervention, and an
independent measured clearance and settling predicate. Bound exit state
with measurement error included. An arrival gap must start from the
actual prior entry or exit with clearly declared reference and must
cover measured **ready** time, not just first exit. Deliberately test
shorter gaps, both inlet offsets and repeated reuse. Record both valid
and failing schedules. A passing trial in which the operator manually
restored the pose cannot qualify autonomous reuse.

Then mate an actual receiver: transform outgoing position, velocity,
spin, orientation and timestamp into the receiver's frame. Require the
whole robust exit envelope to be included in its inlet domain. Include
ongoing clearance/support and the next arrival guard. Validate the same
physical assembly and event identities in the semantic view.

## D. Evidence and claims

Each row stores trace/video hashes, stock/custom identity, geometry version,
ball/rebuild/batch identifiers, input envelope and uncertainties,
expected and observed exit/pose, timestamps with bounds, ready predicate
and duration, interventions, fault category and all failure evidence.
Measure different units and assemblies; trials on one unchanged fixture
are correlated and do not characterize production tolerances.

Under an explicitly independent Bernoulli model, zero failures in N
trials has one-sided 95% upper failure bound 1 - 0.05^(1/N).
100 successes give about 2.95%, not zero; 2,995 independent successes
are needed for a 0.1% upper bound. This statistical claim is not a proof
for every real trajectory. A mathematical certificate requires validated
hybrid dynamics, nonempty robust parameter/input domains, completeness
of allowed behaviors, universal safety/progress and readiness plus
port composition. No frozen numeric hardware tolerances, validated
hybrid model or stock qualification exist at this checkpoint.
