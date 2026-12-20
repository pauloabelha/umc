# Fixed round extractor does not transfer to fed pocket

At each of 960/1920/3840 Hz, six total directed empty sweeps (both initial
signs at every rate) covered both ends and had zero solver contact between
rocker and fixed obstacles. Loaded test: 18 cases per rate and arm; both
intact and sensor extractor produce 54/54 matching floors and exactly
one flip with jaws intact. The intact finger contacts every ball after
appropriate floor arrival and 71.875–176.042 ms after midpoint. All
54 active balls still contact the rocker after 1.8 s. Terminal z relative
to the center spans −0.044 to +0.114 mm. Zero balls clear the independent
30 mm exit threshold; zero unloaded transitions; zero rocker/obstructor
solver contacts. The sensor arm registers no finger contacts and also
zero exits. These are collision observations, not actual hardware.

This architecture consumes the two fixed spheres but does not produce
release. The fingers' ability to reach the ball at the correct phase
is not enough; take continued confinement seriously rather than inferring
an inadequate impact impulse uniquely. Do not shift this sphere repeatedly.
Next candidate, unexecuted: a pivoted support lip held closed through
loading, physically opened by a stationary cam only on the descending
side after midpoint, releasing before latch recovery; a gravity return
or torsion spring closes it when cam contact ends. A complete criterion
must add no jam during closure and an independent next reentry without
manual reset. The hinge, spring and cam reaction remain explicit; if a
single simple piece cannot satisfy both opening and closure, report the
added-part cost or reject.

Reproduce from installed UMC project root:
`EMPTY=1 BALL_DENSITY=1000 node path/to/integrate.mjs` then
`BALL_DENSITY=1000 node path/to/integrate.mjs`.
