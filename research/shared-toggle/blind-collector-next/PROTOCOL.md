Freeze one change: rotate the existing collector assembly about its floor
center so its +z end slopes down 55mm over 240mm rather than up. The initial
quaternion, negative rotation about x, raises the +z end. Side walls retain
their relation to the floor by rotating their translation offset when the
collector pitch changes. No geometry of read or blind rockers, clearances,
output acceptance, drop fixture, or simulation parameter changes. Replay the
guide control byte-for-byte, then apply existing checks without retuning.

Supplemental observer replay (not a change to the accepted run): after a B
outlet crossing, record three seconds with no reinjection. Require no renewed
rocker contact and the read rocker to stay within 0.02 rad of its expected
stop on every step, in the four initial-state/coupling combinations.
