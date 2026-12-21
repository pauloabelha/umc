# Does lowering a station close the two-handoff return?

Audit the staged `YA → ZB → YA` prefix of every intact T call in
the pinned three-station fixture from `53ec1d0f4a8a1c135e747de489665cd0bcb5f59b`.
This asks whether translations in elevation alone can join two fixed
outlet/entry states, not whether some other entry trajectory can work.

Add only a snapshot observer for full velocity and angular velocity,
and log the bracketing snapshots at every accepted outlet. Require
exact byte identity of the uninstrumented event trace after field
removal. Use both original rates and initial bits, and an independent
wire/prefix check. Extract only the two consecutive Common receiver
crossings in T. Use the larger head of the two endpoints at each
crossing and upper-bound total kinetic energy with I ≤ mr² and
r = 0.011 m. Record the largest upper head across all complete examples
for each leg separately (generous: even if the two maxima cannot
coexist, grant both).

Required staged entry states are rest at ZB +0.260 m and YA +0.073 m.
Also report a separate sensitivity case replacing the ZB entry with
the previously qualified isolated +0.150 m rest drop, keeping the
source head bounds fixed explicitly as a conditional calculation,
not a prediction of the changed flight. Reject passive datum-only
translation if the lossless head lower bound summed over the two
handoffs is positive. Existing cuts remain in the baseline trace;
exclude them from head extraction. Reproduce exact summary twice.
