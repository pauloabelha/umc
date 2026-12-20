# First passive extraction finger: rejected at fit

Split rails support the captive marble across a z slot. A fixed sloped
interceptor on each side was intended to take over support and guide the
marble out in z when the rocker has already crossed center. No trigger
moves the interceptor, releases the ball, or changes a constraint.
Both controls retain the same split rails; only the interceptor's
collision is disabled in controls.

The layout fails a more basic test: a stationary finger contacts the
moving pocket/rail on its very first integration step in all 18 active
cases. None reaches midpoint. Two coarse cases subsequently leave the
pocket before midpoint (one has a registered marble/finger contact);
neither is valid release. At every integration rate the sensor controls
cross and hold in 6/6, but retain the marble for all 2s. Full pass is 0/36.
This trial rejects its geometry, not the post-center extraction hypothesis.
Before testing balls again, check the swept volume of the empty rocker
against every fixed part; an insertion finger may need an axial slot in
the rocker with more than just a divided floor.

Reproduce with `UMC_REPO=/path/to/umc node release.mjs > rerun.json`.
All 36 receipts including the explicit first arm/finger contact are retained.
