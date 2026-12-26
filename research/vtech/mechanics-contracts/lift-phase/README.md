# The powered return is a mechanical component, not free transport

**Scope:** one original estimated ferry model, one nominal release, eight
arrival phases, two numerical time steps. No actual stock qualification.
All 30 local static source dependencies byte-match the pinned VTech commit
4fac0cf3b1f9212f0f02c173bac342e6f7508ca2. Source motor drive is kinematic;
Rapier 0.20.0; no model changes or post-release intervention.

## Result

The original semantic ferry accepts any marble ID and returns it at the
outlet. The physical backend does not yet establish the same contract.
The source observer marks one of the nominal samples as escaped.

| Empty-wheel wait (s) | 240 Hz result / time after release (s) | 480 Hz result / time after release (s) |
|---:|---:|---:|
| 0 | escape 1.654 | exit 6.210 |
| 1.125 | exit 7.083 | exit 4.085 |
| 2.250 | exit 5.950 | exit 3.956 |
| 3.375 | exit 8.833 | exit 3.835 |
| 4.500 | exit 4.708 | exit 4.708 |
| 5.625 | exit 3.579 | exit 8.581 |
| 6.750 | exit 3.454 | exit 3.456 |
| 7.875 | exit 3.329 | exit 3.329 |

The result changes with time-step resolution even at the same nominal
initial phase. Seven common successful samples differ in outlet timing
by up to 5.002 s. Thus neither a fixed semantic duration nor an
all-phase successful bounded handoff has been validated. The escape is a
counterexample to the tested numerical model's unconditional transport
claim, not a measured failure of a VTech wheel or proof that the
continuous mechanical trajectory escapes. All successful observations
are first exits, not ready-to-reuse certificates. Phase is an inlet
variable requiring future envelope/admission analysis.

## Height, energy, torque

The ferry's modeled input/outlet centerline rise is 60 mm. At catalog
mass 5 g and g=9.81 m/s² this gives 2.943 mJ gravitational energy
difference if the center offsets agree. In the 15 observed successes the
actual sampled potential increase is 2.886–2.899 mJ, and the sampled
translational kinetic energy increase is 0.368–0.378 mJ.
The backend does not expose spin in its snapshot, and the rotor runs at
prescribed angular speed regardless of load. These measurements are
**not motor work**, electrical consumption, or efficiency. A real
certificate must include full ball motion, actual reaction torque,
drive capability, and continuous motor draw even when no ball is present.

The earlier layout proof uses the gravitational height budget, not an
energy meter. The original two-bit counter audit records four 60 mm
rises per lap. Their nominal gravitational difference sums to 11.772 mJ;
only if each lift does not draw down other stored energy and if supplied
work is nonnegative does this become a lower bound on its lift work.
No claim that the existing fixture satisfies that hypothesis. The
height-only reduced candidate is still unplaced and has no measured
power estimate.

## Mechanical ledger

LiftEnergy.lean uses a common exact nonnegative energy quantum for a
closed, explicitly chosen system boundary. An actual step must establish
before + supplied = after + lost (if work can be exported, the boundary
must account for it; the simplified ledger assumes no unrecorded export).
The list ledger telescopes. A cycle returning to the same *whole-system*
stored energy requires supplied work equal to dissipation, not the sum
of all rises. A finite initial energy budget cannot support arbitrarily
many passive steps with uniformly positive loss. A single rise can
consume initial kinetic or other stored energy even with zero external
work. The conditional lift bound records the missing hypothesis or
allows a bounded drawdown explicitly.

Nine Lean theorems checked at 4.24.0, warnings-as-errors, standard axioms
only. height_alone_not_work supplies a concrete energy-transfer
counterexample. finite_passive_budget rules out unbounded
positive-loss recirculation without supply. These are conditional
arithmetic identities, not an inferred complete mechanical energy law.

## Reproduce

From this folder, with the pinned repository available:

    python pin_sources.py /path/to/umc > /tmp/lift-source-pin.json
    cmp source-pin.json /tmp/lift-source-pin.json
    node sweep.mjs /path/to/umc > /tmp/lift-receipt.json
    python verify.py
    lean -DwarningAsError=true LiftEnergy.lean
    sha256sum -c SHA256SUMS

The archive verifier independently checks the frozen receipt, including
terminal outlet bounds or escape depth and the energy arithmetic.
A new replay should compare its receipt with the frozen one, recording
any changed result rather than overwriting the original. No claim of
convergence, statistically independent trials or hardware reliability.
