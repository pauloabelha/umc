# Lowering one station does not close this return

Every intact T call in the staged design starts `YA → ZB → YA`.
The two Common exits and next inlets make a closed elevation
constraint even though the logical state changes on the way.

| Handoff | Maximal source head | Required next rest height |
| --- | ---: | ---: |
| YA.Common → ZB | −18.126 mm | 260.000 mm |
| ZB.Common → YA | 55.515 mm | 73.000 mm |

These are generous bounds from 128 traversals of each leg, across both
rates and starting bits. If the difference between station datums is
(d_Z-d_Y), a passive first handoff requires it to be at most
−278.126 mm; the second requires it to be at least +17.485 mm.
There is no solution even with independently chosen continuous datums,
so whole-cell translations cannot rescue these staged states. Granting
lossless transfer, the head shortfall across the pair is at least
**295.611 mm**. This is per passage of the pair, not an estimate of
motor efficiency or an assertion about all connections.

If one merely substitutes the previously qualified 150 mm static ZB
target and **holds the measured source heads fixed**, the incompatibility
is still 185.611 mm. The latter number does not use trajectories released
at 150 mm and is not a bound on a redesigned geometry. A fast moving
ball could enter differently; qualify that geometry as a new experiment.

Replay returned byte-identical summaries twice and reproduced the
original trace hash after removing the observer data. Run
`bash replay.sh /path/to/checkout | cmp receipt.json -`. These are
measurements in a staged collision surrogate, not a stock VTech trial.
