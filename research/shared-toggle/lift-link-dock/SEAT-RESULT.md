# Side seats carry static closing load, but invalidate the dry cycle

At both step rates, a fixed pair of seats on the counterweights carries
an incremental axial reaction under the declared 5.417 mN blade force.
The intact loaded blade stays 1.644° open, clear of the 0° joint limit.
The cut seats carry no impulse and the blade goes to the limit. Measured
seat normals are axial in the sample; no unintended seat contact
impulse was recorded in the static samples.

| Hz | Unloaded → loaded seat reaction | Loaded angle | Loaded follower stroke | Loaded bearing error |
| ---: | ---: | ---: | ---: | ---: |
| 960 | 1.636 → 12.231 mN | 1.644° | 0.137 mm | 0.0122 mm |
| 1920 | 1.639 → 12.232 mN | 1.644° | 0.146 mm | 0.0031 mm |

The 11 mm lever screen gives incremental 0.1165 mN·m at both
rates, above the 0.0534 mN·m threshold. This is an incremental
contact-moment diagnostic, not the fraction of external load borne
by a manufactured stop: the seat sum and applied blade moment need
not balance alone, as linkage geometry and preload reactions change.

**Do not advance to marble trials.** The untouched dynamic criterion
rejects four of six worlds. Both pad cuts pass. Intact hold opening
(78.99° / 79.13°), peak overlap (0.199 / 0.186 mm) and bearing
(0.224 / 0.112 mm) pass; intact worst away-stroke (0.280 / 0.276 mm)
exceeds 0.25 mm. Both rod-cut gates rotate to about 83.08° instead
of staying within 5°. The design starts at 0° with a 0.45 mm
hard overlap against the seats. An assembly-time collision correction
can therefore move the otherwise unrestrained balanced gate after
the rod is cut. This is a concrete confound, not yet a demonstrated
explanation of the complete time history.

Next assemble the mechanism initially at a common, geometrically
clear seated angle, initializing the blade, carriage and rod from
that same geometry rather than forcing any angle during the run.
Freeze this test before execution. Compare rod-cut time histories and
log the timing of peak intact away-stroke relative to seat impact.
If a free, accurately initialized rod-cut blade still leaves the
closed envelope, that is a new failure. Keep all limits unchanged.

Reproduce from the repository root:
```sh
cd research/shared-toggle/lift-link-dock
node probe.mjs --seat-sweep > /tmp/umc-link-seat.json
sha256sum -c seat.sha256
```
