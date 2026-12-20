# Passive capture-and-drop outlet

The fixed opposed jaws terminate at y=19 mm in the local standalone frame.
Their 26 mm free span exceeds the 18 mm marble diameter. With real
contact, small restitution, and constant gravity, the column removes
horizontal speed before a separately fixed cup receives the ball.
Jaws are made sensors, not moved, in the negative control. Inputs start
inside the outlet; no upstream handoff is assumed.

| Hz | Fixed cup / active | Fixed cup / sensor | Moving floor / active | Moving floor / sensor | Moving retention / active |
|---:|---:|---:|---:|---:|---:|
| 960 | 18/18 | 0/18 | 18/18 | 6/18 | 0/18 |
| 1920 | 18/18 | 0/18 | 18/18 | 6/18 | 0/18 |
| 3840 | 18/18 | 0/18 | 18/18 | 6/18 | 0/18 |

Worst exit speed component in the fixed-cup test is 0.01875 m/s,
versus 0.75 m/s for disabled jaws. In the separate moving-pocket test,
the shaft and split cup are inherited, and the outlet is translated
to the opening center computed from the initial rocker angle. Six
motor-driven empty sweeps, a diagnostic only, clear both stops without
solver contact against the outlet. During loaded runs the shaft only
has its passive detent. All intact trials touch the corresponding
floor but none spends any sample of the late quarter-second inside
the declared cup retention window. This is positive delivery
evidence and negative retention evidence. Do not present as a
working transfer or evidence of actual hardware.

Reproduce from the UMC checkout with its existing Rapier dependency:
`node path/to/outlet.mjs`,
`node path/to/moving-pocket.mjs`,
`EMPTY=1 node path/to/moving-pocket.mjs`.
The exact input and gate were fixed before the runs; see PROTOCOL.md.

## Diagnostic follow-up: retention window versus actual escape

The zero in the retention column above means zero samples in the
predeclared **center** window, not proof of a ball escaping. With the
unchanged geometry at 1920 Hz and 0.55 m/s, tracing both initial bits at
−2, 0, and +2 mm shows six balls retained to 1 s in a cup corner. Both
floor rails and the downhill wall retain solver contact. Final absolute
local x is 49.44–49.52 mm, compared with nominal cup center 60 mm;
local y is −92.47…−92.53 mm. Axial excursion is <0.181 mm and
final linear speed <0.30 mm/s. Final rocker angle is ≈0.78472 rad in
magnitude (initial π/4); the cup did not swing out from under the ball.
No escape event was observed in these six traces.

This locates the failure at the release alignment contract: the tilted
flat floor rolls the ball to its downhill wall, 1.48–1.56 mm beyond the
radius of the locked center window. Do not widen the gate after the run.
A visible inboard curved centering land or a deeper cup with a separately
built passive exit can be compared in a new preregistered run; require
release at both signed orientations before claiming equivalence.
The full trace includes rail and wall indices, COM, angle, velocity,
and supplied detent torque, not individual constraint reaction torques.

    node path/to/pocket-trace.mjs | gzip -n

### Center criterion versus observed escape
In six matched trace cases at 1920 Hz the balls **did not escape**.
They sat in the downhill wall/floor corner through the end of the
one-second trace, at mirrored local |x| 49.44–49.52 mm; the registered
center window was 60 mm ±9 mm. Both floor rails and the downhill wall
support the settled pose; the z excursion stayed below 0.181 mm.
The acceptance failure remains, but the next design must either center
this stable corner or prove function and release from it. Do not infer
a bounce-out from the aggregate 0/54 metric. Reproduce the detailed
trace with `node research/shared-toggle/mechanics/capture-drop-min/pocket-trace.mjs`;
the byte hash of the saved raw JSON is in `corner-traces.sha256`.
