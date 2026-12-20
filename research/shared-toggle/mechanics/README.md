# Two entrances, one bit: mechanical downselect

**Status: proposed geometry and pre-registration. No collision run or physical demonstration.** The stock inventory is evidence about documented product contents and one observed alternating exit, not about the internal shape or side actuation of the unidentified T-gate. The [official Corkscrew Rush page](https://www.vtechkids.com/product/detail/20334) documents a see-saw track but neither bistability nor a second writable entrance. In the repository, the Ferris wheel is documented as a height restorer, not a state-dependent dispatcher. Do not put a stock label on the candidate.

## One captive rocker, two lanes

A clear snap-in housing carries a single pivoted rocker spanning two physically partitioned lanes. The left lane is the ordinary toggle; the right lane is the bypass toggle. An integral captive flexure and two hard stops give the entire rocker one bistable degree of freedom. Its position is visible through the cover. No exterior protrusion is needed except a protected setup/reset control; the housing, captive rocker and axle/flexure are an initial construction target, not a verified molded part count. Neither lane gets its own latch.

| Entry | Initial rocker | Required exit | Final rocker |
|---|---|---|---|
| R | 0 | R0 | 1 |
| R | 1 | R1 | 0 |
| W | 0 | Wout | 1 |
| W | 1 | Wout | 0 |

**Make selection precede change.** In each lane a rocker nose deflects the incoming marble into one of two fixed throats. The throat's splitter must capture the old-state choice before the marble contacts a lower drive face. Those two lower faces deliver opposite signed torques about the *same* axle. A flush lip or drop separates the marble from the sweep of the new-state face so that the latter cannot drive a second toggle. In R the throats stay separate. In W they merge below the drive zone, forming a fixed, isolated exit; the fork is mechanically useful but is not a visible branch in the public contract. A two-layer cross-section may be needed to separate the nose and lower faces through the entire sweep. Merely attaching a symmetric push tab to the centerline does not guarantee reversal from both stops.

**Energy and readiness.** For each state and lane, the measured energy available after capture must exceed the measured detent barrier plus contact/friction losses, and stop rebound must not re-cross that barrier. Neither inequality alone proves success: one must also clear pinch points and ensure the post-toggle path falls beyond the opposite cam. Attach a track to Wout without coupling it back to an R exit. The next marble may enter only after ready; in a one-marble circuit this becomes a lower bound on return transit time and a geometry check, not an externally timed release.

## Competing mechanisms

1. **Stock switch plus bypass coupling:** mount a clip on the actual T-gate only after identifying the molded part and measuring both stable positions. Let two W followers driven from separate capture throats act on opposite sides of the same clip. Fast to prototype; backlash, detachment, friction, or unverified access could kill it. This would be a modified VTech design.
2. **Indexed cam wheel:** W puts one unidirectional half revolution into a two-position wheel via two equivalent ratchet teeth. The same wheel selects R; let the marble enter the chosen fixed throat before that throat's mechanical actuator indexes the wheel. Visible angle and shared state; likely more captive moving pieces, return spring reset, and tooth skips/double feeds. Best fallback if the rocker cannot reliably clear its opposite face.
3. **Independent R and W toggle assemblies, no linkage:** rejected logically. W's exit can be correct while W fails to alter the next R branch. Two lanes do not imply shared state. Nor does wiring both W sides together provide W if that same output merge erases the required distinct R exits.

## Smallest decisive test

Bench fixture: guarded tray, transparent housing, adjustable entry ramp, marked axle, phone video frame counts, separate R0/R1/Wout trays. Begin with one marble and no motor. For each documented reset, label expected outputs before release; record all attempts. Required words from both initial states: R, W, RR, RW, WR, WW, RWWR, WRRW. Repeat RWWR without touching the gate between traversals; a release jig can reposition one *captured* marble for isolated testing but does not demonstrate autonomy. Next stage add closed-loop transport and verify a composed trace. The W-to-R test is essential: for initial 0, WR must reach Wout then R1 then finish at 0; an independent W rocker or mechanically dead W falsifies this while making Wout look fine.

Provisional matrix before test: 3 approach speeds anchored to measured stock ramp envelope, 3 lateral offsets spanning measured connector play, both initial states, both entrances, 10 repeated passes per cell (360 isolated trials). Report the measured envelope and counts, not guessed millimeters. Zero wrong exits, wrong retained bits, double toggles, jams, escapes or repairs in the declared matrix to pass this screen; record settling time separately. Add a destructive control: disengage the W drive while leaving its open transport path; Wout may still be observed, but WR must fail the R branch contract. If implemented with collision simulation, the same geometry and hinge must generate the outcomes, observers only decode: archive shapes, friction, mass, integration step, trace, and a rerun with a smaller step. An animated endpoint table is not collision evidence.

For a child: connect the two color-coded entrances and the three trays. Set the rocker to 0, predict WR, then repeat with W twice. Explain what changed by pointing at the single rocker, not by reading a counter display. Initial design budget to validate with an adult-built prototype: one captive mechanism, two input ramps, three marked output tracks, supports and tray; ≤10 minutes to assemble the teaching witness after familiarization; no loose pins or exposed pinch point. This is not a bill of materials or safety certification. Price and count every actual transport component, including crossings, lift, and return, separately before any scale claim.

## Executed contact-torque screen: the cam is not reliable

Run inside the repository, or set `UMC_REPO` to a checkout with the existing
Rapier 0.20.0 installation:

```sh
node research/overnight-20261220/mechanics/contact-screen.mjs
ROCKER_DAMPING=15 node research/overnight-20261220/mechanics/contact-screen.mjs
```

This screen supplies the already selected side at release. It tests only the contact
torque stage, not old-state routing, branch retention, W merge, reset or repeated
operation of a single instantiated machine. The ball is gravity-driven; rigid-body
contacts move the shared rocker about a revolute joint. A smooth angle-only
double-well torque models the passive detent. Angular damping is a modeling
parameter, not a demonstrated toy component. Pass was held fixed across runs:
solver contact, exactly one zero-angle crossing, at least 0.18 rad of retained
opposite tilt, and marble below the contact zone at 0.5 s. The geometry and speed
grid are synthetic, not stock VTech measurements.

| Angular damping | 480 steps/s | 960 steps/s | 1920 steps/s |
|---|---:|---:|---:|
| 3.5 | 8/36 | 16/36 | 16/36 |
| 15, exploratory variant | 32/36 | 36/36 | 32/36 |

All 24 no-cam controls had no angular crossing. The 3.5 variant's failures
crossed zero twice. With damping 15, the apparent perfect 960 Hz row did not
survive the finer timestep: all four 0.75 m/s centered cases crossed twice.
Thus a single-rate demo would incorrectly accept this cam. These data establish
contact-induced state reversal in this model and falsify robust single switching
over this particular grid. They do not identify whether the second crossing comes
from continued contact or rebound; record last contact, second crossing, stop
impact and angular energy separately in the next diagnostic. Add a clearance drop
or a cam shape that moves away after actuation; initially do not change both.

`contact-screen-relative-limit-invalid.json` is an archived debugging attempt,
not a candidate result. Angular joint limits were incorrectly shifted from the
common datum; even the no-cam controls moved toward the wrong limit. This motivated
the absolute stop bounds used in the reported screen.
