# Isolated common feed to the raised side

A single overhead input delivers the same ball pose, velocity and offset
to both initial selector configurations. An *inverted* fixed selector
pose (vane angle −bit×45°) routes via collision toward the same side as
the high end of a notional rocker whose pose is +bit×45°. Two fixed box
wells centered at x = ±68 mm catch the ball. The physical divider and both
wells remain identical between states and controls. There is no scripted
routing or mid-run change. The sign inversion is embodied here only by
the **initial placement** of a fixed vane, not a linkage in the running
machine. This is a target for an inverse-coupled selector subassembly.

Grid: 960/1920/3840 Hz, both states, down speeds 0.35/0.55/0.75 m/s,
and offsets −2/0/+2 mm. Pass requires vane contact, no divider contact,
correct first receiving-well contact, and >0.25 s of accumulated floor
contact within the 1 s interval.

| Hz | Correct raised-side catch | Vane absent |
|---|---:|---:|
| 960 | 18/18 | 0/18 |
| 1920 | 18/18 | 0/18 |
| 3840 | 18/18 | 0/18 |

All controls hit the divider without a well receipt. Neither static well
actuates nor represents the moving pocket; its dimensions and elevation
are not a qualified mechanical interface. The next system test needs a
visible inverse linkage or a fixed crossover, matched arrival velocity
and capture region, and an isolated load/release loop without manual
access to rocker state. No repeated-use or kit claim.

Reproduce `UMC_REPO=/path/to/umc node inlet.mjs > rerun.json`.
