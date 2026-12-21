Use the pinned three-lever netlist from 53ec1d0. Enumerate S and T
at each legal boundary (x,0,0). At each internal transfer record the
three bits after contact, original output port, and pending feed.
A memoryless selector after a complete merge is allowed to know all
three lever bits and the fixed lane chosen before the merge, but not
clock phase, speed, spin, event history, or caller. This generous screen
does not implement bit sensing or allow free nonlocal access in hardware.

Enumerate all static lane partitions of the six internal output ports:
a lane is valid iff post-contact bits determine the pending feed within
that lane. Compare to an ordinary fixed-outlet one-destination merge.
Require paired event-level negative witnesses for invalid merges.
Cross-check the modeled relevant states against all archived 150-mm
collision observations; do not reinterpret the fixture's teleportation
as a powered merge. A feasible partition is an information audit only.
