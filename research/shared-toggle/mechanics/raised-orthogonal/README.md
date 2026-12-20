# Orthogonal selector on the same moving shaft

The selector is a rectangular plate mounted at a right angle to the
rocker's reference beam. The groove and cross-pin can be keyed to the
one shaft; there is no second latch or reversing gearbox.

```text
shaft bit    reference beam    orthogonal plate line    exit / raised side
    0            −45°                   +45°                  left
    1            +45°          +135° ≡ −45° mod 180°         right
```

A plate's line is unoriented. The +45° slope falls toward left and the
−45° slope falls toward right. A gravity-fed ball enters from one unchanged
overhead inlet. The simulated shaft is dynamical, revolute, bistable,
and models a passive detent; the plate has no independent orientation.
The cup on the reference beam would be raised on the receiving side.
That moving cup is **not** present here: fixed floor/side walls at ±68 mm
provide a measurable catch interface. No latch-flipping cam in this test.

Test both initial poses, offsets ±2/0 mm, downward speeds 0.35/0.55/0.75
m/s, and 960/1920/3840 Hz. Require correct first well floor contact,
accumulated floor contact over 0.25 s, no divider strike and **no latch
midpoint crossing during the entire 1 s run**. Sensor control retains
selector mass and removes contact.

| Hz | Correct isolated catch, no flip | Vane-sensor catch |
|---|---:|---:|
| 960 | 18/18 | 0/18 |
| 1920 | 18/18 | 0/18 |
| 3840 | 18/18 | 0/18 |

Smallest old-side angle ~0.784829 rad versus initial π/4 = 0.785398 rad.
Controls all contact the central divider without a well receipt.
This establishes the sign inversion on the actual shaft collider,
not delivery into a raised moving cup, a flip, or reliable release.
The next integration gate compares passive approach to the
real pocket's moving region, then capture-before-actuation and unloaded
release. Timing a second intervention from simulator state is not an
implementation of either stage.

Run `UMC_REPO=/path/to/umc node orthogonal.mjs > rerun.json`; output
matches archived 108 outcomes byte-for-byte.
