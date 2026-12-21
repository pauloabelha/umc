# Supported lift capture on two arrival times; full intake fails

Node 24.24.0, lockfile Rapier 0.20.0, local solver length unit 0.06 m.
Compare `node research/shared-toggle/lift-tray-capture/capture.mjs` against
`raw.json`. Two complete runs gave byte-identical results.

- Solid: 4/8 satisfy the frozen receipt (0.05 and 4.60 seconds at both
  rates). A real floor impulse supported the same marble at dock and
  again after the tray lifted at least 50 mm.
- Solid failures: .30 arrives as the lift begins ascending; it receives
  no barrier impulse, crosses with the tray 46–47 mm up, and falls.
  The .55 arrival receives a barrier impulse but escapes with the tray
  56 mm up and falls. This is reproduced at both rates.
- All 8 pad cuts stop before the entry threshold. All 8 tray-floor cuts
  lack tray floor support (even when a crossing survives). In the 4.60
  barrier cuts, floor support begins before 5.0 s, at 4.967/4.970 s;
  the visible downstream crossing alone would miss this premature entry.
  The early .05 barrier-cut rows are allowed to enter; they are not the
  retention-control case.

The direct pad couples equal vertical travel. At bottom it lowers the
slider from the +1 mm stop to about -41 mm, but it cannot release a
42 mm stroke by the 10 mm dock boundary on a rising drive. Closing must
be made independent of a one-to-one vertical displacement. Next isolate
a passive short-travel cam or lever that releases the spring near bottom
and preserves a genuine supported entry. Freeze its geometric and impulse
gates before trying the original arrivals again.

The tray remains captive at the top: no discharge, downstream routing,
second circuit traversal, VTech qualification or hardware was tested.
