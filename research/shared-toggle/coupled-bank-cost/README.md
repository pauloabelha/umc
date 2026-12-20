# Cost challenger: two mechanically coupled shaft banks

This changes the *physical primitive proposal*, not the Minsky table.
Replace operational replication of a bit across many separate Fig. 3(e)
detents with one shaft per logical bit. A shaft has exactly one retained
angle and detent. Multiple visible vanes keyed to that shaft read
the position from distinct rail positions. Separate touch actuators
must each rotate that same shaft to the opposite position from either
old pose, then permit the ball to exit along their own fixed transport
line. The active state carrier is the common shaft itself and is
not a merely assumed synchronized set of separate latches.

The circuit has no code-driven mechanism behind either contract. The
*ideal checker* models each proposed lane separately, with every
destination hard-wired before a run; it assumes its two behaviors
have been realized and tests only the resulting circuit. Wheels,
keys, gears, support bearings and detents must actually enforce the
contract if a bench variant is built. In particular, if spheres
moving through a selector can shift the shared shaft across its
detent, the read premise fails. If all vane inertia, bearing
friction and shaft twist make a touch actuator too weak, the
write premise fails. No physical qualification is claimed.

| Local cell cost item | Prior explicit primitive network | New ideal bank challenger |
|---|---:|---:|
| Independently retained physical state locations | 1,666 | 2 proposed shaft detents |
| Individually addressed nonmutating read rails (new type) | synthesized | H 7, L 14 |
| Individually addressed blind actuator rails | synthesized | H 3, L 7 |
| Separate active contact stations in proposed unit | count through 1,666 original parts | 21 vanes + 10 actuators minimum |
| Angle-dependent actuator approach faces, if two per station | not comparable | approximately 20 total |
| Fixed output connector obligations | 4,998 | 2×21 read exits + 10 through exits = 52 |
| External input/exit identities | 7 in, 9 moves + halt | same |
| Local visits | 832–1,434 (original gadget visits) | 2–4 (new bank contacts, not seconds) |

Count the 52 routed outputs as logical connectors, not 52 easy
straight tracks: crossings, merging into the same next cells, vertical
separation, lane-return fittings, and recirculation each need layouts.
A simple flat single row with 18 mm ball diameter plus 4 mm allocated
pitch margin gives 22 mm pitch as a budgeting assumption: H has
10 stations (≈220 mm field), L has 21 (≈462 mm). Two side-by-side
independent nonoverlapping shaft rows would sum to about 682 mm
with no end supports or transport. Stacked/alternated mounts may
reduce width but increase height and alignment burden. These numbers
are dimensional planning estimates, not a bound or a fit result.

## Validation and single decisive experiment

Run python3 bank.py. The checker compares all 132 calls of the prior
cell exactly in trace order, keeps both bits through interleaved
requests, checks all 28 independent expected cases and stops on any
one of seven cut high-to-low read connector wires. All 132 matched.
54 calls use two contacts, 71 use three, and seven use four.
The two banks and the actuators, selectors and connector identifiers
are explicit in receipts.json. This tests substitutability only at
the *ideal* port/transition boundary. It has no timing/torque data.

The right next experiment is a two-location same-shaft test, not a
31-station build. Mount two selector locations at known spacing plus
one blind release actuator. Start in either stable pose, alternate
and repeat selector inputs, require no state change, actuate from
both poses, remove the ball, and read from the farther end. Disable
the coupling without blocking the actuator path and require the
far read to fail the new-state contract. Record first-clearance and
flip chronology, release and rebound, read/actuator torque margins,
shaft twist, and all active releases. Measure how the same actuator
margin scales when passive station inertia is added. If the common
shaft does not meet both far-end read and two-state same-entry
writes, do not promote this cost projection.
