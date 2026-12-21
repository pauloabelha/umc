# Short-throw empty rotary gate

Freeze before execution. Substitute an overhead rotary paddle, a short
external follower and a constant torsional return spring for the slider.
The paddle hinge is 32 mm above the track datum and its blade extends
28 mm. A round pin on a 7 mm lever receives downward contact from the
tray pad. The lever shaft and paddle are one rigid assembly. Evaluate
solid and pad-sensor controls at 960 and 1920 Hz with the previous
unchanged 5.5 s drive cycle and 0.06 m solver length unit, no marble.
Start closed at top and descend through an entire initial stroke before
recording two bottom visits. No pose switch when crossing a threshold.

Accept only if the lower edge is at least 23 mm above datum at the bottom
stations, ≤9 mm once the tray has risen 10 mm and thereafter, and these
conditions repeat at both rates. During descent while tray ≥10 mm, lower
edge must be ≤9 mm as well. Require actual pad-to-pin impulse on both
downstrokes, and no solid guide contact with the rotating assembly.
Matched pad-sensor controls must stay closed, no impulse-driven
opening or changes to the spring. Record both transitions and all
failures. Use the whole lower-edge bound from rotation, not the hinge
height. This is an empty geometric/dynamics gate, not ball retention.

Second variant frozen after first result. The horizontal shaft may graze
the support walls: their tops touch its closed underside at 31 mm, while
the minimum underside in the angular sweep is about 30.586 mm. Lower
only the wall tops to 27 mm, retaining the old -13 mm bottom and all
solid floor parts. Keep original rail height as comparator; report
which exact body pairs receive guide forces. Keep the same thresholds
and compare complete 5.5 s cycles beginning at the top; associate the
downstroke, bottom and upstroke from the same visit.

Third diagnostic, frozen after relieved walls removed all guide impulse
without reaching bottom opening. Keep relieved rails and original pad
underside. Compare original 4 mm tall pad to 26 mm thick pad, preventing
the pin from emerging above the pad at the held station. No changes to
spring, drive or pivot. Archive center/angle samples and pad impulses before,
at, and after arrival at bottom. Report independently whether the load
side switched or the end shape drove the pin out of its horizontal span.

Fourth diagnostic: the thick pad leaves the pin within pad projection
but has several millimeters of penetration at the dock. Test a 10×
lighter torsional spring (110/s², damping 12/s), against the original
1100/35, with identical relieved rails and thick pad. Also compare 4 and
16 solver iterations, with all acceptance gates unchanged. Record the
held pin overlap and check actual clearances; an opened blade alone is
not a success if away closure or matched control fails.
