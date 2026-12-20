# Eight consecutive increments on the unmodified taper fixture

Freeze before loading. Run one 5 g ball of radius 11 mm from each of
00, 01, 10, 11 at 960 and 1920 Hz. Repeat all eight with only the original
return floor cut. Use candidate B's exact assembly, preflight, initialization,
drives and crossing apertures. One world per run, one release, no intervention.
Record directed chord crossings with time brackets and offsets, both physical
rocker signs, every sign change, and the last sample. Times and displacements
are in seconds and metres. A near edge means within 0.5 mm of a lateral or
height limit and must be reported. No interpolation credit for a skipped port.

1. Rerun the static check. Require agreement with the stored positive or
   cut prefix through the previous stopping point, including the ordered
   lane, common collector, four crests, three seams and, where reached,
   the four return waypoints, physical reader and second completion.
   Check against the corresponding taper record at identical ticks.
2. For every intact run require eight consecutive collector exits by
   the original ball, hence seven physical returns and two overflows.
   At each increment the old word 0 or 2 predicts low, 1 predicts
   high-left and 3 predicts high-right. Require the actual lane followed by
   collector, state equal to old word plus one modulo four at both and
   after 250 ms. Check retention through the next reader entry when reached.
3. For each required return demand sequential directed crossings of the
   four lift crests and their three intervening seams, then south, east,
   eastern-end, north and reader. Reader x offset must have magnitude under
   15 mm with height strictly between 4 and 25 mm and forward speed positive.
   Additional lane or collector crossings disqualify the run.
4. In each matched cut require the first increment, all four lifts, no
   reader return and no second completion. Stop upon falling below −0.65 m,
   250 ms after the eighth collector exit, or after 48 s without reaching
   the next collector exit. The timeout cannot qualify an intact run.
5. Require all eight intact and all eight cuts. Report failures and
   partial sequences, regardless of whether the gate passes. The target
   is bounded repeatability of this CPU fixture only.
