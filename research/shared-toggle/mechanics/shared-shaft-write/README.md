# A gravity write propagates over the same shaft and changes a remote read

Two mechanisms share a rigid shaft that physically spans station centers
130 mm apart: a near U-pocket at 60 mm lever arm and a far orthogonal
selector. A 9 mm-radius ball of density 1000 kg/m³ (measured 3.054 g)
starts at rest in the raised near pocket. A *second*, independently
injected ball tests the far reader at the preregistered fixed t=1.2s;
the injection does not read either angle or contact. Near/far positions
are fixed and the ball receives no state-dependent updates. The
simulation runs 2.2 seconds. No release finger, recirculation, or
automated replenishment is present.

Compare (i) a visibly split shaft with both initial angles *equal*, writer
unchanged; and (ii) replacing only the near pocket floor by a sensor
to retain inertia but remove its contact force. Split shafts have a
different connecting-rod inertia. Enough to test that an uncoupled
reader does not change merely because another station changes.

| Geometry / floor | Near flip | Far flip | Correct conditioned far catch |
|---|---|---|---:|
| Common shaft / solid | once | once (same rigid body) | 6/6 complement |
| Split shafts / solid | once | none | 6/6 old |
| Common shaft / sensor | none | none | 6/6 old |
| Split shafts / sensor | none | none | 6/6 old |

Both initial signs and 960, 1920, 3840 Hz. To pass the flipped branch,
writer crosses only once and before 1.2 seconds, both read-time angles
are settled (angular speed <0.10 rad/s, angle magnitude >0.60 rad), and
the reader makes physical vane contact and catches in the required
well for >0.25 s without striking the divider. In controls the far
well must encode the old state. The two shaft angles are observations
of *one physical body* in the coupled arm, not two stores.

The writer remains in contact through the end of every active run.
**This shows mechanical transmission of a change while loaded**, not
unloaded retention, a complete reusable write, a single-ball operation,
or a stock/real hardware result. Separate released-write and remote-read
experiments cannot be convolved into that stronger claim.

`UMC_REPO=/path/to/umc node write.mjs > rerun.json` matches runs.json.
