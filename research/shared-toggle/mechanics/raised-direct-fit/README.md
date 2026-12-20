# Orthogonal shaft to moving cup: direct layout misses

The orthogonally mounted moving selector retains its common overhead input.
The earlier two static receiving wells are replaced by actual split-wall
pockets on the same revolute body, each at local x = ±60 mm and y = −100 mm.
No ball is inserted or repositioned by software; each trial starts at
the common inlet. No release guide. Putting the pocket floor below the
selector is necessary to even attempt a direct gravity transfer.

In either old state the raised floor center is at |x| = 113.14 mm and
world y = 51.72 mm at initialization. When the ball falls through that
elevation it is only 39.91–42.76 mm off center on the appropriate side.
All 54 enabled cases miss the moving pocket floors outright (0/18 at
each of 960/1920/3840 Hz). The 54 vane-sensor controls are also retained.
The traced displacement at nominal pocket-floor level is evidence
for the shortfall, not a certificate about every possible cup shape.

Do not reuse the fixed-well coordinates as if they were reachable cup
coordinates. This direct layout requires a separate transfer. A guide
would have to move the ball roughly 70 mm outward from that measured
flight location before the cup opening and keep outside the swept
volume of the cup walls. A plausible next design gains elevation by
bringing an incoming guide above the shaft and feeding the selected
pocket from above through a clear axial route; a passive horizontal
transfer at the current floor elevation cannot be assumed. This does
not rule out a mechanically different layout.

`UMC_REPO=/path/to/umc node direct.mjs > rerun.json` reproduces 108 trials.
