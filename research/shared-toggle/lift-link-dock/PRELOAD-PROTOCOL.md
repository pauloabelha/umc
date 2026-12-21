# Replace sagging guide motor with a preloaded return spring

Only change the guide's return law; leave tray motion, gate spring,
geometry, stops, links, pad/rod cuts, solver and the frozen windows and
acceptance criteria from PROTOCOL.md intact. No ball. Replay the exact
original guide as default; the --preload variant applies an explicit
anchored spring/damper with a fixed preload in the +Y direction. The
anchor is the stationary enclosure, not the tray or controller. Below
the upper stop, compression increases the return force; positive
upwards velocity reduces it. This is a constitutive spring/damper proxy,
not a timing-based command or a manufactured spring qualification.
Do not tune after reading the results.

The prior defect has a quantitative prediction: the guide-only
1 g follower sits 7.918 mm below the upper stop at equilibrium with the
old return motor. Replace this with 12.81 mN upper-stop preload
(9.81 mN dead weight plus 3.0 mN margin), stiffness 0.25 N/m, and
damping 0.015 Ns/m (roughly half-critical for the isolated follower).
Quasistatic net uplift for guide alone is 3.0 mN at the upper stop and
5.3 mN at the lower stop, before load from gate/rod. This is one frozen
candidate, not a sweep. Record actual spring and contact force at
dock and after release. A pass requires the same original contact,
bearing, travel, reset and control gates at both rates.
