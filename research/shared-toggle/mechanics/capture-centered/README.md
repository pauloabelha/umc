# Centered common T entrance versus mirrored launch

This model replaces the previous T actuator's old-state-dependent mirrored
launch with one gravity-driven entrance at x≈0, identical for both states.
Two opposed cam faces share the same revolute carrier. At either nominal
initial pose, the associated face is 6 mm to that state's side of the
vertical center and 38 mm below the pivot. Downward contact at that side
gives torque toward the opposite state if its impulse acts downward at
the offset. The S selector/divider and S cam geometry remain unchanged.
The T lane still has no downstream connector or guide.

| Hz | T real cam contact | T latch reversal | Largest T advance from starting equilibrium toward midpoint |
|---|---:|---:|---:|
| 960 | 18/18 | 0/18 | 34.61 µrad |
| 1920 | 18/18 | 0/18 | 26.59 µrad |

Cam sensors: no T solver cam contact and no reversal. S still clears 18/18
per timestep, then contacts the cams; early contact remains in two fine
cases. The revised carrier includes repositioned T cam masses, so S is
a monitored check, not bitwise identical to the prior model.

The modeled barrier is k·(π/4)^4/4 ≈ 380.5 µJ. Over the entire trajectories
the largest increase in T detent potential was 8.12 pJ at 960 Hz and 5.42 pJ
at 1920 Hz (not a bound on total impulse work; angular kinetic energy and
dissipation are excluded). Thus the direct short-lever impact puts the
carrier nowhere near its midpoint. The outcome does not rule out opposed
faces that act via a longer guided tappet: that proposal needs sustained
positive work above the barrier and enough travel to carry the state
past center, then a stop that cannot return that work across the barrier.
Do not adjust gate acceptance or claim a functioning state-blind part
from the common launch.

Reproduce with `UMC_REPO=/path/to/umc node centered.mjs`, compare with
`runs.json`. Both rates and all 144 outcomes retained; exact repeat verified.
