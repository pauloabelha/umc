# A stationary inlet exposes the reset race

The previous fixture started the marble inside the lift. Here it starts
on a **fixed lower feed, outside the moving tray**. One open-loop
carrier drives all three lanes. The upper dock is unchanged.

| Condition | Feed → tray → dock contact → own outlet | Full frozen gate |
|---|---:|---:|
| Arrival near the bottom dwell (two cycles) | 12/12 | 0/12 |
| Center lane, arrival 0.55 s into stroke | 2/2 | 0/2 |
| Center lane, arrival 4.60 s into return | 0/2 | 0/2 |
| Bottom-dwell arrivals, non-solid lower floors | 0/12 | 0/12 |

There are two separate findings. The inherited early-escape observer
fires at *first carrier contact* on all 14 eventual deliveries, while
the marble is still entering and upstream of the old interior boundary.
It was designed for a marble initially inside. We retain the frozen
zero passes. An entry/exit detector should establish entry before
calling an upstream sample an escape; it must not erase the failures.

The late arrivals **actually fall**, at both rates, after feed and
tray contact but before any release or docking. Likewise, making only
the lower floor non-solid abolishes supported delivery. None of the
sampled carrier poses intersected the fixed feeds or receivers, which
does not prove clearance between samples. Nothing here establishes
sensor-free arbitrary-phase acceptance or recirculation.

Next test: put a passive buffer ahead of the falling gap and release
the waiting marble mechanically only at the bottom dock. Keep the
two observed late-arrival failures as controls. This is custom UMC,
not an unmodified stock VTech gate, and still does not reach a relay inlet.

Reproduce: `set -o pipefail; bash replay.sh /path/to/research/checkout | cmp receipt.json -`.
