# Fixed-vane old-state branch capture

This Rapier 0.20.0 experiment isolates routing *before* any actuation. A falling
9 mm-radius marble strikes a fixed 45° vane; mirroring the vane at initialization
represents the two old latch states. A downstream solid splitter establishes
two channels. There is no position-triggered control, applied torque, latch
mutation, or velocity repair. The receipt is below the splitter crown with
lateral clearance exceeding the splitter half-width plus one marble radius.
Success requires the expected exit sign, vane contact and no splitter contact.
The negative control removes the vane, not the splitter.

| Step rate | Vane enables correct capture | Vane removed: exit | Vane removed: splitter collision |
|---|---:|---:|---:|
| 960 Hz | 18/18 | 0/18 | 18/18 |
| 1920 Hz | 18/18 | 0/18 | 18/18 |

Grid: two mirrored states, initial down speeds of 0.35, 0.55 and 0.75 m/s,
initial lateral offsets of −2, 0, and +2 mm. All 72 receipts are in runs.json.

From the UMC repo, run `node research/shared-toggle/mechanics/capture/capture.mjs`
after npm ci; if running outside the repo, set UMC_REPO to the checkout. This
demonstrates a fixed pose can select a throat by collision, not that an actual
movable vane stays put long enough or that the captured marble has sufficient
energy to flip the shared latch. Next test must put selector and cam on a
common movable carrier and check capture precedes first actuation.
